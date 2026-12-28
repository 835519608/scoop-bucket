# scoop-bucket 公共 PowerShell 库（由 bin/hook.ps1 加载）
#
# 对外 API:
#   Install-PersistDataLinks / Uninstall-PersistDataLinks / Remove-ScoopPersistOriginals / Ensure-FolderExists
#   Test-RealPath / Test-RealDirectory / Resolve-ScoopLinkTarget / Initialize-VscodePortableData
#   Remove-NsisExtractCrumbs / Remove-VendorShortcuts / Remove-DesktopShortcuts
#   Clear-CurrentAppVendorShortcuts / Set-ShortcutAppUserModelId
#   Ensure-ScoopRegKey / Set-ScoopRegString / Set-ScoopRegDefault
#   Install-MetaTraderPortable / Install-MetaTraderLaunchers
#   Test-AdminElevation / Assert-AdminElevation / Test-AdminElevationOrWarn
#   Stop-ScoopAppProcesses / Stop-ScoopAppProcessesUnderPath / Stop-ScoopService / Start-ScoopService
#   Remove-ScoopService / Set-ScoopServiceBinPath
#   Clear-ScoopAppCompatRunAsAdmin / Repair-ScoopHkcuRunPath / Repair-ScoopScheduledTaskAction
#   Update-VscodeVersionedPaths / Disable-AppBuiltInUpdater / Deny-AppUpdaterExecution
#
# Mapping: Label, Source, Target, EnsureTarget（可选）
# 联接规则统一：源若已是 Junction 则跳过迁移，只重建联接；实目录则先迁入 persist 再联接。
# 各 app 写在 hooks/<app>/persist.ps1，由 bin/hook.ps1 按 phase 自动加载：
#   $persistMappings · $vendorShortcutExtraNames · $stopProcessNames · $updaterPatterns（可选）

#region 路径判定（跳过已有联接，避免把 persist 再拷回 portable）

function Test-RealPath {
    param ([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    return [bool]($item -and -not $item.LinkType)
}

function Test-RealDirectory {
    param ([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-RealPath -Path $Path)) { return $false }
    return [bool]((Get-Item -LiteralPath $Path -Force).PSIsContainer)
}

function Resolve-ScoopLinkTarget {
    <#
    .SYNOPSIS
      把 Scoop current 联接/符号链接解析到真实目录；非链接时返回解析后的原路径。
    #>
    param ([Parameter(Mandatory = $true)][string]$Path)
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType -and $item.Target) {
        $target = @($item.Target)[0]
        if ($target) { return [string]$target }
    }
    return [string]((Resolve-Path -LiteralPath $Path -ErrorAction SilentlyContinue).Path)
}

#endregion

#region 底层：目录联接

function Remove-DirectoryLink {
    param (
        [Parameter(Mandatory = $true)]
        [string]$LinkPath,
        [switch]$Log
    )
    if (-not (Test-Path $LinkPath)) { return }
    $item = Get-Item -LiteralPath $LinkPath -Force -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType) {
        # 直接删除 reparse point 本身（不跟随到目标，不受安全删除/回收站策略影响）
        try {
            if (($item.Attributes -band [System.IO.FileAttributes]::ReadOnly) -ne 0) {
                $item.Attributes = $item.Attributes -bxor [System.IO.FileAttributes]::ReadOnly
            }
            $item.Delete()
            if ($Log) { info "[scoop-bucket] Removed $($item.LinkType): $LinkPath" }
        } catch {
            Write-Warning "[scoop-bucket] Failed to remove link: $LinkPath ($($_.Exception.Message))"
        }
        return
    }
    Remove-Item -Path $LinkPath -Force -Recurse -ErrorAction SilentlyContinue
}

function New-DirectoryLink {
    param (
        [Parameter(Mandatory = $true)]
        [string]$LinkPath,
        [Parameter(Mandatory = $true)]
        [string]$TargetPath
    )
    New-Item -Path $TargetPath -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null
    if (Test-Path -LiteralPath $LinkPath) {
        $existing = Get-Item -LiteralPath $LinkPath -Force -ErrorAction SilentlyContinue
        if ($existing -and $existing.LinkType) {
            try { $existing.Delete() } catch { Remove-DirectoryLink -LinkPath $LinkPath }
        }
        else {
            Remove-Item -Path $LinkPath -Force -Recurse -ErrorAction SilentlyContinue
        }
    }
    New-Item -ItemType Junction -Path $LinkPath -Target $TargetPath -Force -ErrorAction Stop | Out-Null
}

#endregion

#region NSIS / 7z 解压残渣

function Remove-PathQuiet {
    <#
    .SYNOPSIS
      静默删除文件/目录（支持 * 通配）。用 .NET 直接删除，避开 PowerShell Remove-Item
      在受限环境/回收站不可用时的 fail-closed 拦截；仅用于应用目录内部清理。
    #>
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Path,
        [switch]$Recurse
    )
    foreach ($p in $Path) {
        if (-not $p) { continue }
        $items = @()
        if ($p -match '[\*\?\[]') {
            $items = @(Get-Item -Path $p -Force -ErrorAction SilentlyContinue)
        }
        else {
            $it = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
            if ($it) { $items = @($it) }
        }
        foreach ($it in $items) {
            try {
                if ($it.PSIsContainer) {
                    if ($it.LinkType) {
                        [System.IO.Directory]::Delete($it.FullName, $false)
                    }
                    else {
                        [System.IO.Directory]::Delete($it.FullName, [bool]$Recurse)
                    }
                }
                else {
                    if (($it.Attributes -band [System.IO.FileAttributes]::ReadOnly) -ne 0) {
                        $it.Attributes = $it.Attributes -bxor [System.IO.FileAttributes]::ReadOnly
                    }
                    [System.IO.File]::Delete($it.FullName)
                }
            }
            catch {
                # 尽力清理，失败留给后续覆盖/重试
            }
        }
    }
}

function Remove-NsisExtractCrumbs {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Path
    )
    if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { return }
    Remove-PathQuiet -Path @("$Path\`$*", "$Path\Uninst*", "$Path\uninst*") -Recurse
}

function Remove-VendorShortcuts {
    <#
    .SYNOPSIS
      删除桌面/开始菜单里「非 Scoop Apps」的厂商 .lnk。
      静默参数（如 NSIS /NS）经常被国产安装器忽略；安装后再清一次才可靠。
      永不触碰 ...\Start Menu\Programs\Scoop Apps\ 下的快捷方式。
    #>
    param (
        [string[]]$Names = @(),
        [string[]]$TargetPathContains = @(),
        [string[]]$Roots = @(),
        [switch]$Log
    )

    if (($Names.Count -eq 0) -and ($TargetPathContains.Count -eq 0)) { return }

    if (-not $Roots -or $Roots.Count -eq 0) {
        $Roots = @(
            [Environment]::GetFolderPath('Desktop')
            (Join-Path $env:PUBLIC 'Desktop')
            (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs')
            (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
        )
    }
    $Roots = @($Roots | Where-Object { $_ -and (Test-Path -LiteralPath $_) })

    $shell = $null
    if ($TargetPathContains.Count -gt 0) {
        $shell = New-Object -ComObject WScript.Shell
    }

    $wantNames = @(
        foreach ($n in $Names) {
            ($n -replace '\.lnk$', '').Trim()
        }
    ) | Where-Object { $_ }

    foreach ($root in $Roots) {
        Get-ChildItem -LiteralPath $root -Filter '*.lnk' -Recurse -ErrorAction SilentlyContinue |
            Where-Object {
                # 保留 Scoop Apps 启动入口；也不动 Startup（开机启动 ≠ 重复图标）
                $_.FullName -notmatch '[\\/]Scoop Apps[\\/]' -and
                $_.FullName -notmatch '[\\/]Startup[\\/]' -and
                $_.DirectoryName -notmatch '[\\/]Startup$'
            } |
            ForEach-Object {
                $lnk = $_
                $base = [System.IO.Path]::GetFileNameWithoutExtension($lnk.Name)
                $hit = $false

                foreach ($want in $wantNames) {
                    if ($base -eq $want) { $hit = $true; break }
                }

                if (-not $hit -and $shell -and $TargetPathContains.Count -gt 0) {
                    try {
                        $target = [string]$shell.CreateShortcut($lnk.FullName).TargetPath
                        foreach ($frag in $TargetPathContains) {
                            if ($target -and $frag -and $target.IndexOf($frag, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                                $hit = $true
                                break
                            }
                        }
                    } catch {}
                }

                if (-not $hit) { return } # ForEach-Object: next item
                if ($Log) { info "[shortcut] remove $($lnk.FullName)" }
                Remove-Item -LiteralPath $lnk.FullName -Force -ErrorAction SilentlyContinue
            }
    }
}

function Remove-DesktopShortcuts {
    <#
    .SYNOPSIS
      仅清理用户桌面与公共桌面的 .lnk（按名称）。不影响开始菜单。
    #>
    param (
        [string[]]$Names = @(),
        [switch]$Log
    )

    if ($Names.Count -eq 0) { return }

    $roots = @(
        [Environment]::GetFolderPath('Desktop')
        (Join-Path $env:PUBLIC 'Desktop')
    )
    Remove-VendorShortcuts -Names $Names -Roots $roots -Log:$Log
}

function Get-ManifestShortcutNames {
    <#
    .SYNOPSIS
      当前 manifest.shortcuts 的显示名列表（第二段，可含子目录如 7-Zip\7-Zip File Manager）。
    #>
    $names = [System.Collections.Generic.List[string]]::new()
    $m = $manifest
    if (-not $m -and (Get-Variable -Name manifest -Scope Global -ErrorAction SilentlyContinue)) {
        $m = $global:manifest
    }
    if ($m -and $m.shortcuts) {
        foreach ($s in @($m.shortcuts)) {
            if ($null -eq $s) { continue }
            if ($s -is [System.Collections.IList] -and $s.Count -ge 2 -and $s[1]) {
                [void]$names.Add(([string]$s[1]).Trim())
            }
        }
    }
    return @($names | Where-Object { $_ } | Select-Object -Unique)
}

function Remove-ObsoleteScoopAppShortcuts {
    <#
    .SYNOPSIS
      删掉 Scoop Apps 里「指向本 app、但不在当前 manifest.shortcuts 中」的旧 .lnk。
      Scoop 升级时只按新名单创建、不删改名后的旧入口（如 7-Zip.lnk → 7-Zip\7-Zip File Manager.lnk）。
    #>
    param ([switch]$Log)

    if (-not $app) { return }

    $allowed = Get-ManifestShortcutNames
    $allowedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($n in $allowed) { [void]$allowedSet.Add($n) }

    $scoopAppsDirs = @(
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Scoop Apps')
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Scoop Apps')
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

    $frags = @("\apps\$app\")
    if ($dir) { $frags += [string]$dir }

    $shell = New-Object -ComObject WScript.Shell
    foreach ($root in $scoopAppsDirs) {
        Get-ChildItem -LiteralPath $root -Filter '*.lnk' -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
            $lnk = $_
            try {
                $target = [string]$shell.CreateShortcut($lnk.FullName).TargetPath
            } catch { return }
            $pointsHere = $false
            foreach ($frag in $frags) {
                if ($target -and $frag -and $target.IndexOf($frag, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                    $pointsHere = $true
                    break
                }
            }
            if (-not $pointsHere) { return }

            $rel = $lnk.FullName.Substring($root.Length).TrimStart('\')
            if ($rel.EndsWith('.lnk', [StringComparison]::OrdinalIgnoreCase)) {
                $rel = $rel.Substring(0, $rel.Length - 4)
            }
            if ($allowedSet.Contains($rel)) { return }

            if ($Log) { info "[shortcut] remove obsolete Scoop Apps entry: $rel" }
            Remove-Item -LiteralPath $lnk.FullName -Force -ErrorAction SilentlyContinue
        }

        # 清掉因此留下的空子目录（如仅含已删 7-Zip.lnk 时不误删仍有 File Manager 的 7-Zip\）
        Get-ChildItem -LiteralPath $root -Directory -Recurse -ErrorAction SilentlyContinue |
            Sort-Object { $_.FullName.Length } -Descending |
            ForEach-Object {
                if (-not (Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue | Select-Object -First 1)) {
                    Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
                }
            }
    }
}

function Clear-CurrentAppVendorShortcuts {
    <#
    .SYNOPSIS
      当前 Scoop 应用：只留 Scoop Apps 里「当前 manifest 声明」的入口。
      - 桌面/开始菜单（非 Scoop Apps）：Target 指向本 app，或名称命中 ExtraNames / 快捷方式叶名 → 删
      - Scoop Apps：指向本 app 但不在当前 shortcuts 名单里的旧 .lnk → 删（补 Scoop 升级不删旧名的缺口）
    #>
    param (
        [string[]]$ExtraNames = @(),
        [switch]$Log
    )

    if (-not $app) { return }

    $frags = [System.Collections.Generic.List[string]]::new()
    [void]$frags.Add("\apps\$app\")
    if ($dir) { [void]$frags.Add([string]$dir) }

    $labels = [System.Collections.Generic.List[string]]::new()
    foreach ($n in $ExtraNames) {
        if ($n) { [void]$labels.Add([string]$n) }
    }
    foreach ($n in (Get-ManifestShortcutNames)) {
        # 子目录名只取叶名做厂商根目录匹配（Programs\Cursor.lnk）；完整相对路径留给 Scoop Apps 白名单
        $leaf = [System.IO.Path]::GetFileName($n)
        if ($leaf) { [void]$labels.Add($leaf) }
        if ($n -notmatch '[\\/]') { [void]$labels.Add($n) }
    }
    $unique = @($labels | Where-Object { $_ } | Select-Object -Unique)

    # 名称 + Target：清桌面与开始菜单中的厂商副本（永不碰 Scoop Apps）
    Remove-VendorShortcuts -Names $unique -TargetPathContains @($frags | Select-Object -Unique) -Log:$Log

    # Scoop 升级改名后的残留（仍在 Scoop Apps 内）
    Remove-ObsoleteScoopAppShortcuts -Log:$Log
}

#endregion

#region 快捷方式 AppUserModelID（任务栏图标）

# WScript.Shell 无法写 System.AppUserModel.ID；Steam 等声明显式 AUMID 的应用
# 若开始菜单 .lnk 没有同名 AUMID，任务栏会落到空白占位图标。
function Set-ShortcutAppUserModelId {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [string]$AppUserModelId,
        [Parameter(Mandatory = $true)]
        [string]$TargetPath,
        [string]$Arguments = '',
        [string]$WorkingDirectory = '',
        [string]$IconLocation = '',
        [int]$IconIndex = 0,
        [string]$Description = ''
    )

    if (-not ([System.Management.Automation.PSTypeName]'ScoopBucketShell.Lnk').Type) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;

namespace ScoopBucketShell {
    [ComImport, Guid("00021401-0000-0000-C000-000000000046")]
    public class CShellLink {}

    [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown),
     Guid("000214F9-0000-0000-C000-000000000046")]
    public interface IShellLinkW {
        void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder f, int cch, IntPtr fd, int flags);
        void GetIDList(out IntPtr ppidl);
        void SetIDList(IntPtr pidl);
        void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder n, int cch);
        void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string n);
        void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder d, int cch);
        void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string d);
        void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder a, int cch);
        void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string a);
        void GetHotkey(out short w);
        void SetHotkey(short w);
        void GetShowCmd(out int c);
        void SetShowCmd(int c);
        void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder p, int cch, out int i);
        void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string p, int i);
        void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string rel, int reserved);
        void Resolve(IntPtr hwnd, int flags);
        void SetPath([MarshalAs(UnmanagedType.LPWStr)] string f);
    }

    [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown),
     Guid("0000010b-0000-0000-C000-000000000046")]
    public interface IPersistFile {
        void GetClassID(out Guid id);
        [PreserveSig] int IsDirty();
        void Load([MarshalAs(UnmanagedType.LPWStr)] string f, int mode);
        void Save([MarshalAs(UnmanagedType.LPWStr)] string f, [MarshalAs(UnmanagedType.Bool)] bool remember);
        void SaveCompleted([MarshalAs(UnmanagedType.LPWStr)] string f);
        void GetCurFile([MarshalAs(UnmanagedType.LPWStr)] out string f);
    }

    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    public struct PROPERTYKEY { public Guid fmtid; public uint pid; }

    [StructLayout(LayoutKind.Explicit)]
    public struct PROPVARIANT {
        [FieldOffset(0)] public ushort vt;
        [FieldOffset(8)] public IntPtr p;
        [FieldOffset(8)] public long forceSize;
    }

    [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown),
     Guid("886d8eeb-8cf2-4446-8d02-cdba1dbdcf99")]
    public interface IPropertyStore {
        void GetCount(out uint n);
        void GetAt(uint i, out PROPERTYKEY key);
        void GetValue(ref PROPERTYKEY key, out PROPVARIANT pv);
        void SetValue(ref PROPERTYKEY key, ref PROPVARIANT pv);
        void Commit();
    }

    public static class Lnk {
        [DllImport("ole32.dll")]
        static extern int PropVariantClear(ref PROPVARIANT pv);

        const ushort VT_LPWSTR = 31;

        static PROPERTYKEY AppUserModelIdKey() {
            return new PROPERTYKEY {
                fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"),
                pid = 5
            };
        }

        public static void Write(
            string lnk, string target, string args, string workdir,
            string icon, int iconIndex, string desc, string appId
        ) {
            var link = (IShellLinkW)new CShellLink();
            link.SetPath(target);
            if (!string.IsNullOrEmpty(args)) { link.SetArguments(args); }
            if (!string.IsNullOrEmpty(workdir)) { link.SetWorkingDirectory(workdir); }
            if (!string.IsNullOrEmpty(icon)) { link.SetIconLocation(icon, iconIndex); }
            if (!string.IsNullOrEmpty(desc)) { link.SetDescription(desc); }
            link.SetShowCmd(1);

            if (!string.IsNullOrEmpty(appId)) {
                var store = (IPropertyStore)link;
                var key = AppUserModelIdKey();
                PROPVARIANT pv = new PROPVARIANT();
                pv.vt = VT_LPWSTR;
                pv.p = Marshal.StringToCoTaskMemUni(appId);
                try {
                    store.SetValue(ref key, ref pv);
                    store.Commit();
                }
                finally {
                    PropVariantClear(ref pv);
                }
            }

            var dir = System.IO.Path.GetDirectoryName(lnk);
            if (!string.IsNullOrEmpty(dir) && !System.IO.Directory.Exists(dir)) {
                System.IO.Directory.CreateDirectory(dir);
            }
            ((IPersistFile)link).Save(lnk, true);
        }
    }
}
'@
    }

    if (-not $WorkingDirectory) {
        $WorkingDirectory = [System.IO.Path]::GetDirectoryName($TargetPath)
    }
    if (-not $IconLocation) {
        $IconLocation = $TargetPath
    }

    [ScoopBucketShell.Lnk]::Write(
        $Path, $TargetPath, $Arguments, $WorkingDirectory,
        $IconLocation, $IconIndex, $Description, $AppUserModelId
    )
}

#endregion

#region MetaTrader（便携收尾 + Scoop .lnk + WinShun 收藏）

function Install-MetaTraderPortable {
    <#
    .SYNOPSIS
      MT4/MT5 共用 post_install：校验 exe、清 setup/uninstall、去重开始菜单、写启动入口。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$AppDir,
        [Parameter(Mandatory = $true)][ValidateSet('metatrader4', 'metatrader5')][string]$App,
        [switch]$Log
    )

    $exeName = if ($App -eq 'metatrader5') { 'terminal64.exe' } else { 'terminal.exe' }
    $terminal = Join-Path $AppDir $exeName
    if (-not (Test-Path -LiteralPath $terminal)) {
        throw "${App}: $exeName missing — portable zip extract failed"
    }

    Get-ChildItem $AppDir -Filter '*setup*.exe' -ErrorAction SilentlyContinue |
        Remove-Item -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $AppDir 'uninstall.exe') -Force -ErrorAction SilentlyContinue

    foreach ($name in @('MetaTrader 4', 'MetaTrader 5')) {
        $menu = Join-Path $env:ProgramData "Microsoft\Windows\Start Menu\Programs\$name"
        if (Test-Path -LiteralPath $menu) {
            if ($Log) { info "[$App] Removing duplicate Start Menu folder: $menu" }
            Remove-Item -LiteralPath $menu -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    Install-MetaTraderLaunchers -AppDir $AppDir -App $App -Log:$Log
}

function Get-IconPngDataUrl {
    param ([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue
        $icon = [System.Drawing.Icon]::ExtractAssociatedIcon($Path)
        if (-not $icon) { return $null }
        $bmp = $icon.ToBitmap()
        $ms = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $url = 'data:image/png;base64,' + [Convert]::ToBase64String($ms.ToArray())
        $ms.Dispose(); $bmp.Dispose(); $icon.Dispose()
        return $url
    } catch {
        return $null
    }
}

function Install-MetaTraderLaunchers {
    <#
    .SYNOPSIS
      Scoop Apps / 应用目录 .lnk（/portable），以及 WinShun 收藏命令 mt4/mt5。
      WinShun 文件搜索只会打开裸 exe（无参数），不要依赖搜到的 terminal*.exe。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$AppDir,
        [Parameter(Mandatory = $true)][ValidateSet('metatrader4', 'metatrader5')][string]$App,
        [switch]$Log
    )

    $isMt5 = ($App -eq 'metatrader5')
    $exeName = if ($isMt5) { 'terminal64.exe' } else { 'terminal.exe' }
    $label = if ($isMt5) { 'MetaTrader 5' } else { 'MetaTrader 4' }
    $keyword = if ($isMt5) { 'mt5' } else { 'mt4' }
    $favId = if ($isMt5) { 'winshun-command:scoop-metatrader5' } else { 'winshun-command:scoop-metatrader4' }

    $exe = Join-Path $AppDir $exeName
    if (-not (Test-Path -LiteralPath $exe)) { return }
    $exeFull = (Resolve-Path -LiteralPath $exe).Path

    $w = New-Object -ComObject WScript.Shell
    foreach ($lnkPath in @(
            (Join-Path $AppDir "$label.lnk")
            (Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Scoop Apps\$label.lnk")
        )) {
        $parent = Split-Path $lnkPath -Parent
        if (-not (Test-Path -LiteralPath $parent)) { continue }
        $lnk = $w.CreateShortcut($lnkPath)
        $lnk.TargetPath = $exeFull
        $lnk.Arguments = '/portable'
        $lnk.WorkingDirectory = $AppDir
        $lnk.IconLocation = "$exeFull,0"
        $lnk.Description = "$label (Scoop /portable)"
        $lnk.Save()
    }
    if ($Log) { info "[mt] shortcut $label.lnk -> $exeName /portable" }

    $scoopRoot = if ($env:SCOOP) { $env:SCOOP } elseif ($scoopdir) { $scoopdir } else { return }
    $favPath = Join-Path $scoopRoot 'persist\winshun\data\favorites.json'
    if (-not (Test-Path -LiteralPath (Join-Path $scoopRoot 'persist\winshun'))) { return }

    $currentDir = Join-Path $scoopRoot "apps\$App\current"
    $exeForCmd = Join-Path $currentDir $exeName
    if (-not (Test-Path -LiteralPath $exeForCmd)) { $exeForCmd = $exeFull }
    else { $exeForCmd = (Get-Item -LiteralPath $exeForCmd).FullName }

    $ico = Get-ChildItem -LiteralPath $AppDir -Filter '*.ico' -ErrorAction SilentlyContinue |
        Sort-Object { if ($_.Name -match '(?i)terminal') { 0 } else { 1 } }, Name |
        Select-Object -First 1
    $iconUrl = if ($ico) { Get-IconPngDataUrl -Path $ico.FullName } else { Get-IconPngDataUrl -Path $exeFull }

    $newEntry = [ordered]@{
        kind             = 'command'
        path             = $favId
        name             = $label
        keyword          = $keyword
        command          = "`"$exeForCmd`" /portable"
        workingDirectory = $(if (Test-Path -LiteralPath $currentDir) { (Get-Item $currentDir).FullName } else { $AppDir })
    }
    if ($iconUrl) { $newEntry.icon = $iconUrl }

    $favorites = @()
    $sort = $null
    $descending = $false
    $manualOrder = $null
    if (Test-Path -LiteralPath $favPath) {
        try {
            $doc = Get-Content -LiteralPath $favPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($doc.format -eq 'winshun-favorites') {
                $favorites = @($doc.favorites)
                if ($doc.sort) { $sort = [string]$doc.sort }
                if ($doc.descending) { $descending = [bool]$doc.descending }
                if ($doc.manualOrder) { $manualOrder = @($doc.manualOrder) }
            }
        } catch {
            $favorites = @()
        }
    }

    $kept = @()
    foreach ($f in $favorites) {
        if ($f.path -eq $favId) { continue }
        if ($f.keyword -and ([string]$f.keyword -eq $keyword)) { continue }
        $kept += $f
    }

    $out = [ordered]@{
        format    = 'winshun-favorites'
        version   = $(if ($iconUrl) { 3 } else { 2 })
        favorites = @($newEntry) + $kept
    }
    if ($sort) {
        $out.sort = $sort
        if ($descending) { $out.descending = $true }
    }
    if ($manualOrder) { $out.manualOrder = $manualOrder }

    New-Item -ItemType Directory -Path (Split-Path $favPath -Parent) -Force | Out-Null
    [System.IO.File]::WriteAllText(
        $favPath,
        ($out | ConvertTo-Json -Depth 8),
        (New-Object System.Text.UTF8Encoding $false)
    )
    if ($Log) { info "[mt] WinShun favorite $keyword -> $exeForCmd /portable" }
}

#endregion

#region 管理员检查

function Test-AdminElevation {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )
}

function Assert-AdminElevation {
    param (
        [string]$Reason,
        [string]$InstallHint
    )
    if (Test-AdminElevation) { return }
    $appName = if ($app) { [string]$app } else { 'this app' }
    $hint = if ($InstallHint) { $InstallHint } else { "scoop install $appName" }
    $reasonText = if ($Reason) { $Reason } else { '需要管理员 PowerShell。' }
    Write-Warning @"

${appName} 安装已中止：${reasonText}
请在「以管理员身份运行」的 PowerShell 中执行：
  ${hint}

"@
    throw "${appName}: administrator privileges required."
}

function Test-AdminElevationOrWarn {
    param ([string]$Message)
    if (Test-AdminElevation) { return $true }
    Write-Warning $Message
    return $false
}

#endregion

#region Windows 服务 / 进程 / 自启

function Stop-ScoopAppProcesses {
    <#
    .SYNOPSIS
      按进程名强制结束（Get-Process -Name，支持通配如 DingTalk*）。
    #>
    param ([string[]]$ProcessNames = @())
    if (-not $ProcessNames -or $ProcessNames.Count -eq 0) { return }
    Get-Process -Name $ProcessNames -ErrorAction SilentlyContinue |
        Stop-Process -Force -ErrorAction SilentlyContinue
}

function Stop-ScoopAppProcessesUnderPath {
    <#
    .SYNOPSIS
      结束可执行文件位于指定目录树下的进程（覆盖安装器生成的辅助进程）。
    #>
    param ([Parameter(Mandatory = $true)][string]$Root)
    if (-not $Root -or -not (Test-Path -LiteralPath $Root)) { return }
    $prefix = $Root.TrimEnd('\') + '\'
    Get-Process -ErrorAction SilentlyContinue | Where-Object {
        try { $_.Path -and $_.Path.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) } catch { $false }
    } | ForEach-Object {
        Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Seconds 1
}

function Stop-ScoopService {
    <#
    .SYNOPSIS
      停服务（可选顺带停相关进程）。不删除服务。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$ServiceName,
        [string[]]$ProcessNames = @(),
        [int]$WaitSeconds = 30
    )

    Stop-ScoopAppProcesses -ProcessNames $ProcessNames

    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if (-not $svc) { return $true }
    if ($svc.Status -eq 'Stopped') { return $true }

    Stop-Service -Name $ServiceName -Force -ErrorAction SilentlyContinue
    for ($i = 0; $i -lt $WaitSeconds; $i++) {
        if ((Get-Service -Name $ServiceName -ErrorAction SilentlyContinue).Status -eq 'Stopped') {
            return $true
        }
        Start-Sleep -Seconds 1
    }
    return ((Get-Service -Name $ServiceName -ErrorAction SilentlyContinue).Status -eq 'Stopped')
}

function Start-ScoopService {
    param (
        [Parameter(Mandatory = $true)][string]$ServiceName,
        [int]$SettleSeconds = 2
    )

    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if (-not $svc) { return $false }
    if ($svc.Status -eq 'Running') { return $true }

    Start-Service -Name $ServiceName -ErrorAction SilentlyContinue
    Start-Sleep -Seconds $SettleSeconds
    if ((Get-Service -Name $ServiceName).Status -ne 'Running') {
        & sc.exe start $ServiceName | Out-Null
        Start-Sleep -Seconds $SettleSeconds
    }
    return ((Get-Service -Name $ServiceName -ErrorAction SilentlyContinue).Status -eq 'Running')
}

function Remove-ScoopService {
    <#
    .SYNOPSIS
      停止并 sc delete 服务。无服务时视为成功；无管理员时警告并返回 false。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$ServiceName,
        [string[]]$ProcessNames = @(),
        [switch]$Log
    )

    [void](Stop-ScoopService -ServiceName $ServiceName -ProcessNames $ProcessNames)

    if (-not (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue)) {
        return $true
    }

    if (-not (Test-AdminElevationOrWarn "[service] $ServiceName`: delete needs admin, skipped")) {
        return $false
    }

    & sc.exe delete $ServiceName 2>$null | Out-Null
    Start-Sleep -Seconds 1
    $gone = -not (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue)
    if ($Log -and $gone) { info "[service] removed $ServiceName" }
    return $gone
}

function Set-ScoopServiceBinPath {
    <#
    .SYNOPSIS
      将已有服务 BinPath 指到可执行文件（通常为 Scoop current Junction 下路径）。
      本机实测：GameViewerService + current Junction 可正常启动。
      已指向目标时不改配置（非管理员重跑也不告警）。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$ServiceName,
        [Parameter(Mandatory = $true)][string]$ExecutablePath,
        [string]$Arguments = '',
        [switch]$Start,
        [switch]$Log
    )

    $exe = $ExecutablePath
    if (-not (Test-Path -LiteralPath $exe)) {
        Write-Warning "[service] $ServiceName`: exe missing: $exe"
        return $false
    }

    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if (-not $svc) {
        if ($Log) { info "[service] $ServiceName not installed, skip BinPath bind" }
        return $false
    }

    $binPath = if ($Arguments) { "`"$exe`" $Arguments" } else { "`"$exe`"" }
    $cim = Get-CimInstance Win32_Service -Filter "Name='$ServiceName'" -ErrorAction SilentlyContinue
    $pathOk = $cim -and ([string]$cim.PathName -eq $binPath)

    if ($pathOk) {
        if ($Start -and $svc.Status -ne 'Running') {
            if (-not (Test-AdminElevationOrWarn "[service] $ServiceName`: start needs admin, skipped")) {
                return $false
            }
            $ok = Start-ScoopService -ServiceName $ServiceName
            if ($Log) {
                if ($ok) { info "[service] $ServiceName started (BinPath already ok)" }
                else { Write-Warning "[service] $ServiceName start failed" }
            }
            return $ok
        }

        if ($Log) { info "[service] $ServiceName BinPath ok ($binPath)" }
        return $true
    }

    if (-not (Test-AdminElevationOrWarn "[service] $ServiceName`: set BinPath needs admin, skipped")) {
        return $false
    }

    [void](Stop-ScoopService -ServiceName $ServiceName)

    & sc.exe config $ServiceName binPath= $binPath | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "[service] $ServiceName`: sc config failed (exit $LASTEXITCODE)"
        return $false
    }

    if ($Start) {
        $ok = Start-ScoopService -ServiceName $ServiceName
        if ($Log) {
            $pathNow = (Get-CimInstance Win32_Service -Filter "Name='$ServiceName'").PathName
            if ($ok) { info "[service] $ServiceName Running binPath=$pathNow" }
            else { Write-Warning "[service] $ServiceName failed to start after BinPath bind" }
        }
        return $ok
    }

    if ($Log) { info "[service] $ServiceName BinPath set: $binPath" }
    return $true
}

# 自启：update 只修路径到 current；卸载用原生 Remove-ItemProperty / Unregister-ScheduledTask。

function Clear-ScoopAppCompatRunAsAdmin {
    <#
    .SYNOPSIS
      清除 $AppDir 下 exe 的 HKCU AppCompat RUNASADMIN（否则 Limited 计划任务会 740）。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$AppDir,
        [switch]$Log
    )
    if (-not $AppDir) { return 0 }
    $root = $AppDir.TrimEnd('\', '/')
    $key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
    if (-not (Test-Path -LiteralPath $key)) { return 0 }
    $removed = 0
    foreach ($p in (Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue).PSObject.Properties) {
        $name = [string]$p.Name
        if ($name -match '^PS') { continue }
        if (-not $name.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { continue }
        if ([string]$p.Value -notmatch '(?i)RUNASADMIN') { continue }
        Remove-ItemProperty -LiteralPath $key -Name $name -Force -ErrorAction SilentlyContinue
        $removed++
        if ($Log) { info "[compat] cleared RUNASADMIN: $name" }
    }
    return $removed
}

function Repair-ScoopHkcuRunPath {
    <#
    .SYNOPSIS
      Run 已存在或 ForceWhenTrue 时，把命令改写到 $ExecutablePath（不替用户强开自启）。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$ValueName,
        [Parameter(Mandatory = $true)][string]$ExecutablePath,
        [string]$Arguments = '',
        [switch]$ForceWhenTrue,
        [switch]$Log
    )
    $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    if (-not (Test-Path -LiteralPath $ExecutablePath)) {
        if ($Log) { Write-Warning "[run] exe missing: $ExecutablePath" }
        return $false
    }
    $existing = $null
    try { $existing = (Get-ItemProperty -LiteralPath $runKey -Name $ValueName -EA Stop).$ValueName } catch {}
    if (-not $existing -and -not $ForceWhenTrue) {
        if ($Log) { info "[run] $ValueName absent, skip" }
        return $false
    }
    $cmd = if ($Arguments) { "`"$ExecutablePath`" $Arguments" } else { "`"$ExecutablePath`"" }
    if ($existing -and ([string]$existing -eq $cmd)) { return $true }
    if (-not (Test-Path -LiteralPath $runKey)) { New-Item -Path $runKey -Force | Out-Null }
    New-ItemProperty -LiteralPath $runKey -Name $ValueName -Value $cmd -PropertyType String -Force | Out-Null
    if ($Log) { info "[run] $ValueName -> $cmd" }
    return $true
}

function Ensure-ScoopRegKey {
    param ([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
    return $Path
}

function Set-ScoopRegString {
    <#
    .SYNOPSIS
      写注册表字符串值；键不存在时自动创建。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Name,
        [AllowEmptyString()][string]$Value
    )
    [void](Ensure-ScoopRegKey -Path $Path)
    New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType String -Force | Out-Null
}

function Set-ScoopRegDefault {
    <#
    .SYNOPSIS
      写注册表键的 (Default) 值；键不存在时自动创建。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$Path,
        [AllowEmptyString()][string]$Value
    )
    Set-Item -LiteralPath (Ensure-ScoopRegKey -Path $Path) -Value $Value
}

function Repair-ScoopScheduledTaskAction {
    <#
    .SYNOPSIS
      计划任务存在时，把首个 Exec 的 Execute 改到 $ExecutablePath。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$TaskName,
        [Parameter(Mandatory = $true)][string]$ExecutablePath,
        [string]$Arguments,
        [switch]$Log
    )
    if (-not (Test-Path -LiteralPath $ExecutablePath)) {
        if ($Log) { Write-Warning "[task] exe missing: $ExecutablePath" }
        return $false
    }
    $task = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if (-not $task) { return $false }
    $a = @($task.Actions | Where-Object { $_.Execute }) | Select-Object -First 1
    if (-not $a) { return $false }
    $arg = if ($PSBoundParameters.ContainsKey('Arguments')) { $Arguments } else { [string]$a.Arguments }
    if (([string]$a.Execute -eq $ExecutablePath) -and ([string]$a.Arguments -eq [string]$arg)) { return $true }
    try {
        $action = if ($arg) {
            New-ScheduledTaskAction -Execute $ExecutablePath -Argument $arg
        } else {
            New-ScheduledTaskAction -Execute $ExecutablePath
        }
        Set-ScheduledTask -TaskName $TaskName -Action $action -ErrorAction Stop | Out-Null
        if ($Log) { info "[task] $TaskName -> $ExecutablePath" }
        return $true
    } catch {
        Write-Warning "[task] $TaskName repair failed: $($_.Exception.Message)"
        return $false
    }
}

#endregion

#region VS Code 系 portable（grokbuild / codebuddy 等共用）

function Update-VscodeVersionedPaths {
    param (
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [Parameter(Mandatory = $true)]
        [string]$AppDir,
        [Parameter(Mandatory = $true)]
        [string]$Version
    )
    if (-not (Test-Path -LiteralPath $FilePath)) { return $false }

    $appFull = [System.IO.Path]::GetFullPath($AppDir).TrimEnd('\')
    $installFolder = Split-Path -Path (Split-Path -Path $appFull -Parent) -Leaf
    $targetVersion = Split-Path -Path $appFull -Leaf
    if (-not $installFolder -or -not $targetVersion) { return $false }
    if ($targetVersion -eq 'current') { $targetVersion = $Version }

    # 持久化 JSON 中保存的是绝对路径（含旧版本目录）。升级后旧目录被删除，
    # 需把 apps\<app>\<旧版本>\ 下的 data\extensions 与 resources\app 路径刷新到当前版本。
    $sep = '(?:\\\\|/)'
    $pattern = '(?i)(' + [regex]::Escape($installFolder) + $sep + ')(?!' +
        [regex]::Escape($targetVersion) + $sep + ')[^\\/"\r\n]+(' + $sep +
        '(?:data' + $sep + 'extensions|resources' + $sep + 'app)' + $sep + ')'
    $text = [System.IO.File]::ReadAllText($FilePath)
    $updated = [regex]::Replace($text, $pattern, '${1}' + $targetVersion + '${2}')
    if ($updated -eq $text) { return $false }

    [System.IO.File]::WriteAllText($FilePath, $updated, (New-Object System.Text.UTF8Encoding($false)))
    return $true
}

function Initialize-VscodePortableData {
    param (
        [string]$AppDir,
        [string]$Version,
        [Parameter(Mandatory = $true)]
        [string]$ProfileDir,
        [Parameter(Mandatory = $true)]
        [string]$RoamingAppData
    )
    if (-not $AppDir) { $AppDir = $dir }
    if (-not $Version -and $AppDir) {
        # Scoop hook 上下文没有 $version 且 $dir 常为 current 联接；从真实版本目录名推导
        $dirLeaf = Split-Path -Path (Resolve-ScoopLinkTarget -Path $AppDir) -Leaf
        if ($dirLeaf -and $dirLeaf -ne 'current') { $Version = $dirLeaf }
    }

    Remove-NsisExtractCrumbs -Path $AppDir

    $dataDir = Join-Path $AppDir 'data'
    $extSrc = Join-Path $ProfileDir 'extensions'
    $extDst = Join-Path $dataDir 'extensions'
    $userDataDst = Join-Path $dataDir 'user-data'
    $argvSrc = Join-Path $ProfileDir 'argv.json'
    $argvDst = Join-Path $dataDir 'argv.json'

    if (!(Test-Path $extDst) -and (Test-RealDirectory -Path $extSrc)) {
        info '[Portable Mode] Copying extensions ...'
        Ensure-FolderExists -Path $dataDir
        Copy-Item $extSrc $dataDir -Recurse -Force
    }
    if (!(Test-Path $userDataDst) -and (Test-RealDirectory -Path $RoamingAppData)) {
        info '[Portable Mode] Copying user data ...'
        Ensure-FolderExists -Path $dataDir
        Copy-Item $RoamingAppData $userDataDst -Recurse -Force
    }

    $versionedFiles = @(
        (Join-Path $extDst 'extensions.json')
        (Join-Path $dataDir 'user-data\languagepacks.json')
    )
    $clpDir = Join-Path $dataDir 'user-data\clp'
    if (Test-Path -LiteralPath $clpDir) {
        $versionedFiles += @(Get-ChildItem -LiteralPath $clpDir -Filter 'tcf.json' -Recurse -File -ErrorAction SilentlyContinue |
                ForEach-Object { $_.FullName })
    }
    foreach ($versionedFile in $versionedFiles) {
        if (-not $Version) {
            warn '[Portable Mode] Cannot determine version for versioned path refresh; skipped.'
            break
        }
        if (Update-VscodeVersionedPaths -FilePath $versionedFile -AppDir $AppDir -Version $Version) {
            info "[Portable Mode] Updated versioned paths in $([System.IO.Path]::GetFileName($versionedFile)) ..."
        }
    }

    $productPath = Join-Path $AppDir 'resources\app\product.json'
    if (Test-Path $productPath) {
        $productText = [System.IO.File]::ReadAllText($productPath)
        $productPatched = [regex]::Replace($productText, ',\s*\r?\n\s*"target"\s*:\s*"user"(?=\s*\r?\n\})', '')
        if ($productPatched -ne $productText) {
            info '[Portable Mode] Removing "target":"user" from product.json ...'
            [System.IO.File]::WriteAllText($productPath, $productPatched, (New-Object System.Text.UTF8Encoding($false)))
        }
        elseif (($productText | ConvertFrom-Json).PSObject.Properties.Name -contains 'target') {
            warn 'Portable mode may be incomplete: unexpected product.json layout.'
        }
    }

    if (!(Test-Path $argvDst) -and (Test-RealPath -Path $argvSrc) -and (Test-RealDirectory -Path $ProfileDir)) {
        info '[Portable Mode] Copying argv.json ...'
        Ensure-FolderExists -Path $dataDir
        Copy-Item $argvSrc $argvDst -Force
    }
}

#endregion

#region 数据目录映射（内部）

function Expand-MappingPath {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [string]$AppDir,
        [Parameter(Mandatory = $true)]
        [string]$PersistDir
    )
    if ($Path -match '^AppData/(.+)$') {
        return (Join-Path $env:AppData $matches[1])
    }
    if ($Path -match '^LocalAppData/(.+)$') {
        return (Join-Path $env:LocalAppData $matches[1])
    }
    if ($Path -match '^ProgramData/(.+)$') {
        return (Join-Path $env:ProgramData $matches[1])
    }
    if ($Path -match '^UserProfile/(.+)$') {
        return (Join-Path $env:USERPROFILE $matches[1])
    }
    if ($Path -match '^\$(?<base>persist_dir|dir)(?<rest>[/\\].*)?$') {
        $baseDir = if ($matches['base'] -eq 'persist_dir') { $PersistDir } else { $AppDir }
        $suffix = $matches['rest']
        if ($suffix) {
            $suffix = ($suffix -replace '^[/\\]+', '') -replace '/', '\'
        }
        return (Join-Path $baseDir $suffix)
    }
    return ($ExecutionContext.InvokeCommand.ExpandString($Path))
}

function Ensure-FolderExists {
    param ([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path $Path)) {
        New-Item -ItemType Directory -Path $Path -Force | Out-Null
    }
}

function Move-FolderContentsToPersist {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Source,
        [Parameter(Mandatory = $true)]
        [string]$Destination
    )
    # 已是联接：内容已在 persist，勿再拷
    if (-not (Test-RealDirectory -Path $Source)) { return }
    Ensure-FolderExists -Path $Destination
    foreach ($entry in (Get-ChildItem -LiteralPath $Source -Force -ErrorAction SilentlyContinue)) {
        Copy-Item -LiteralPath $entry.FullName -Destination $Destination -Force -Recurse -ErrorAction SilentlyContinue
    }
    Remove-Item -Path $Source -Force -Recurse -ErrorAction SilentlyContinue
}

function Set-PersistDataLinks {
    param (
        [ValidateSet('Install', 'Uninstall')]
        [Parameter(Mandatory = $true)]
        [string]$Mode,
        [Parameter(Mandatory = $true)]
        [array]$Mappings,
        [Parameter(Mandatory = $true)]
        [string]$AppDir,
        [Parameter(Mandatory = $true)]
        [string]$PersistDir,
        [switch]$Log
    )
    foreach ($mapping in $Mappings) {
        $sourcePath = Expand-MappingPath -Path $mapping.Source -AppDir $AppDir -PersistDir $PersistDir
        $targetPath = Expand-MappingPath -Path $mapping.Target -AppDir $AppDir -PersistDir $PersistDir

        if ($Mode -eq 'Uninstall') {
            Remove-DirectoryLink -LinkPath $sourcePath -Log:$Log
            continue
        }

        if ($mapping.EnsureTarget) {
            Ensure-FolderExists -Path $targetPath
        }

        # 已联到同一 persist 目标时无需重建 reparse point（避免 Windows 受限环境下删联接失败）
        if (Test-Path -LiteralPath $sourcePath) {
            $existing = Get-Item -LiteralPath $sourcePath -Force -ErrorAction SilentlyContinue
            if ($existing -and $existing.LinkType -and
                [string]::Equals((Resolve-ScoopLinkTarget -Path $sourcePath), $targetPath, [StringComparison]::OrdinalIgnoreCase)) {
                continue
            }
        }

        Move-FolderContentsToPersist -Source $sourcePath -Destination $targetPath
        New-DirectoryLink -LinkPath $sourcePath -TargetPath $targetPath
        if ($Log) {
            info "[Persist] $($mapping.Label): $sourcePath -> $targetPath (Junction)"
        }
    }
}

#endregion

#region 数据目录映射（对外）

function Remove-ScoopPersistOriginals {
    <#
    .SYNOPSIS
      清理 Scoop persist_data 生成的 <name>.original 冗余备份（含只读 Junction），
      避免 scoop cleanup 删除旧版本目录时报 Access denied 并浪费空间。
      备份内容来自新版本包内默认目录，用户数据始终在 persist 中，删除安全。
    #>
    param (
        [Parameter(Mandatory = $true)][string]$AppDir,
        [switch]$Log
    )
    if (-not (Test-Path -LiteralPath $AppDir)) { return }
    Get-ChildItem -LiteralPath $AppDir -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like '*.original' } |
        ForEach-Object {
            if ($_.LinkType) {
                try {
                    if (($_.Attributes -band [System.IO.FileAttributes]::ReadOnly) -ne 0) {
                        $_.Attributes = $_.Attributes -bxor [System.IO.FileAttributes]::ReadOnly
                    }
                    $_.Delete()
                } catch {
                    Remove-DirectoryLink -LinkPath $_.FullName
                }
            }
            else {
                Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
            }
            if ($Log -and -not (Test-Path -LiteralPath $_.FullName)) {
                info "[scoop-bucket] removed persist backup: $($_.Name)"
            }
        }
}

function Install-PersistDataLinks {
    param (
        [Parameter(Mandatory = $true)]
        [array]$Mappings,
        [string]$AppDir,
        [string]$PersistDir,
        [switch]$Log
    )
    if (-not $AppDir) { $AppDir = $dir }
    if (-not $PersistDir) { $PersistDir = $persist_dir }
    Set-PersistDataLinks -Mode Install -Mappings $Mappings -AppDir $AppDir -PersistDir $PersistDir -Log:$Log
}

function Uninstall-PersistDataLinks {
    param (
        [Parameter(Mandatory = $true)]
        [array]$Mappings,
        [string]$AppDir,
        [string]$PersistDir,
        [switch]$Log
    )
    if (-not $AppDir) { $AppDir = $dir }
    if (-not $PersistDir) { $PersistDir = $persist_dir }
    Set-PersistDataLinks -Mode Uninstall -Mappings $Mappings -AppDir $AppDir -PersistDir $PersistDir -Log:$Log
}

#endregion

#region 内置更新器禁用（移动隔离 / 拒绝执行，均可回滚）

function Disable-AppBuiltInUpdater {
    <#
    .SYNOPSIS
      把厂商自带更新器移出安装目录到 persist\_disabled_updaters\<app>\，避免绕过 Scoop 自行更新。
      只移动显式列出的独立更新器文件（绝不碰主程序/DLL/.node），按原相对路径归档以便随时还原。
      每次 install/升级都会重新执行，新版本解包带回的更新器会被再次隔离；同名备份已存在时仅移除新副本。
    #>
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Patterns,
        [string]$AppName,
        [string]$AppDir,
        [string]$PersistDir,
        [switch]$Log
    )
    if (-not $AppName) { $AppName = $app }
    if (-not $AppDir) { $AppDir = $dir }
    if (-not $PersistDir) { $PersistDir = $persist_dir }
    if (-not $AppName -or -not $AppDir -or -not $PersistDir) { return }
    if (-not (Get-Command -Name info -ErrorAction SilentlyContinue)) {
        function local:info([string]$msg) { Write-Host "INFO  $msg" -ForegroundColor DarkGray }
    }

    $quarantineRoot = Join-Path $PersistDir '_disabled_updaters'
    $baseLen = $AppDir.TrimEnd('\').Length

    foreach ($pat in $Patterns) {
        $fullPattern = Join-Path $AppDir $pat
        foreach ($item in @(Get-Item -Path $fullPattern -Force -ErrorAction SilentlyContinue | Where-Object { -not $_.PSIsContainer })) {
            if (-not (Test-RealPath -Path $item.FullName)) { continue }
            $rel = $item.FullName.Substring($baseLen).TrimStart('\')
            $dest = Join-Path (Join-Path $quarantineRoot $AppName) $rel
            $parent = Split-Path -Path $dest -Parent
            if (-not (Test-Path -LiteralPath $parent)) {
                New-Item -ItemType Directory -Path $parent -Force | Out-Null
            }
            if (Test-Path -LiteralPath $dest) {
                # 已有历史归档，不覆盖；仅清掉本次解包带回的副本
                Remove-Item -LiteralPath $item.FullName -Force -ErrorAction SilentlyContinue
                if ($Log) { info "[updater] ${AppName}: removed new copy of $rel (backup kept)" }
            } else {
                Move-Item -LiteralPath $item.FullName -Destination $dest -Force -ErrorAction SilentlyContinue
                if ($Log) { info "[updater] ${AppName}: quarantined $rel" }
            }
        }
    }
}

function Deny-AppUpdaterExecution {
    <#
    .SYNOPSIS
      保留更新器文件，仅对其追加 Everyone 拒绝执行 ACL，阻止厂商自行更新。
      适用于把更新器当作启动必需文件（移走会让主程序报「运行文件丢失」）的应用，如 uu。
      不改文件字节与数字签名，回滚：icacls <file> /remove:d *S-1-1-0
    #>
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Patterns,
        [string]$AppName,
        [string]$AppDir,
        [switch]$Log
    )
    if (-not $AppName) { $AppName = $app }
    if (-not $AppDir) { $AppDir = $dir }
    if (-not $AppName -or -not $AppDir) { return }
    if (-not (Get-Command -Name info -ErrorAction SilentlyContinue)) {
        function local:info([string]$msg) { Write-Host "INFO  $msg" -ForegroundColor DarkGray }
    }
    if (-not (Get-Command -Name warn -ErrorAction SilentlyContinue)) {
        function local:warn([string]$msg) { Write-Host "WARN  $msg" -ForegroundColor DarkYellow }
    }

    $sid = [System.Security.Principal.SecurityIdentifier]::new('S-1-1-0')
    $rule = [System.Security.AccessControl.FileSystemAccessRule]::new(
        $sid,
        [System.Security.AccessControl.FileSystemRights]::ExecuteFile,
        [System.Security.AccessControl.AccessControlType]::Deny
    )
    $baseLen = $AppDir.TrimEnd('\').Length

    foreach ($pat in $Patterns) {
        $fullPattern = Join-Path $AppDir $pat
        foreach ($item in @(Get-Item -Path $fullPattern -Force -ErrorAction SilentlyContinue | Where-Object { -not $_.PSIsContainer })) {
            if (-not (Test-RealPath -Path $item.FullName)) { continue }
            $rel = $item.FullName.Substring($baseLen).TrimStart('\')
            try {
                $acl = Get-Acl -LiteralPath $item.FullName
                $acl.AddAccessRule($rule)
                Set-Acl -LiteralPath $item.FullName -AclObject $acl -ErrorAction Stop
                if ($Log) { info "[updater] ${AppName}: denied execute on $rel" }
            } catch {
                warn "[updater] ${AppName}: failed to deny execute on ${rel}: $($_.Exception.Message)"
            }
        }
    }
}

#endregion
