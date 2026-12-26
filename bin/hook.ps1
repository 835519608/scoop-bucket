# manifest hook 入口：加载 utils.ps1，按 phase 自动 persist / 停进程 / 清厂商图标，再执行 hooks/<app>/<phase>.ps1
# manifest 中一行（仅改末尾路径）:
#   & ((Get-ChildItem (Join-Path $scoopdir 'buckets\*\bin\hook.ps1') -EA SilentlyContinue | Select-Object -First 1).FullName) 'hooks/<app>/post_install.ps1'
# 无额外逻辑时可用 hooks/_shared/post_install.ps1 或 pre_uninstall.ps1（只跑自动收尾）。
#
# hooks/<app>/persist.ps1 可选变量：
#   $persistMappings            — Install/Uninstall-PersistDataLinks
#   $vendorShortcutExtraNames   — Clear-CurrentAppVendorShortcuts -ExtraNames
#   $stopProcessNames           — 卸载阶段 Stop-ScoopAppProcesses（支持 Get-Process 通配）
#   $updaterPatterns            — 安装阶段 Disable-AppBuiltInUpdater（相对 $dir，支持通配，移动到 persist 可回滚）
#   $updaterDenyExecPatterns    — 安装阶段 Deny-AppUpdaterExecution（保留文件仅拒绝执行，适用于必需更新器如 uu）

param (
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$HookRelPath
)

# Scoop 安装上下文已有 info/warn；直接 . hook 调试时补齐，避免 "info not recognized"
if (-not (Get-Command -Name info -ErrorAction SilentlyContinue)) {
    function script:info([string]$msg) { Write-Host "INFO  $msg" -ForegroundColor DarkGray }
}
if (-not (Get-Command -Name warn -ErrorAction SilentlyContinue)) {
    function script:warn([string]$msg) { Write-Host "WARN  $msg" -ForegroundColor DarkYellow }
}

. (Join-Path $PSScriptRoot 'utils.ps1')

$bucketRoot = Split-Path $PSScriptRoot -Parent
$hookRelWin = $HookRelPath -replace '/', '\'
$hookPath = Join-Path $bucketRoot $hookRelWin
$hookLeaf = [System.IO.Path]::GetFileNameWithoutExtension($hookRelWin)

# Scoop 提供 $app；调试或缺省时从 hooks/<app>/... 解析（忽略 _shared）
$hookApp = $app
if (-not $hookApp -and $hookRelWin -match '(?i)^hooks\\(?!_shared\\)([^\\]+)\\') {
    $hookApp = $Matches[1]
}

$installPhases = @('install', 'post_install', 'install_launcher')
$uninstallPhases = @('uninstall', 'pre_uninstall', 'post_uninstall')
$shortcutPhases = $installPhases + $uninstallPhases

# 每调一次 hook 重置，避免上一 app 的变量泄漏
$persistMappings = $null
$vendorShortcutExtraNames = @()
$stopProcessNames = @()
$updaterPatterns = @()
$updaterDenyExecPatterns = @()

if ($hookApp) {
    $persistFile = Join-Path $bucketRoot "hooks\$hookApp\persist.ps1"
    if (Test-Path -LiteralPath $persistFile) {
        . $persistFile
    }
}

if (($hookLeaf -in $uninstallPhases) -and $stopProcessNames -and $stopProcessNames.Count -gt 0) {
    Stop-ScoopAppProcesses -ProcessNames $stopProcessNames
}

if ($hookLeaf -in $installPhases) {
    if ($persistMappings -and $persistMappings.Count -gt 0) {
        Install-PersistDataLinks -Mappings $persistMappings -Log:$true
    }
    # Scoop persist_data 在 post_install 前执行，会留下 <name>.original 备份；清掉避免 cleanup 删旧版失败
    Remove-ScoopPersistOriginals -AppDir $dir -Log:$true
}

# post_uninstall：先拆联接再跑脚本（如 uuyc 清残留实目录）。
# pre_uninstall / uninstall：先跑脚本再拆（如 arke 卸载时仍需读 AppData 联接）。
$uninstallPersistBeforeScript = ($hookLeaf -eq 'post_uninstall')
if ($uninstallPersistBeforeScript -and $persistMappings -and $persistMappings.Count -gt 0) {
    Uninstall-PersistDataLinks -Mappings $persistMappings -Log:$true
}

if (Test-Path -LiteralPath $hookPath) {
    . $hookPath
}
elseif ($hookRelWin -notmatch '(?i)^hooks\\_shared\\') {
    # 已安装的旧 manifest 仍可能引用已删除的 hook；升级/卸载时跳过，避免整次操作失败。
    Write-Warning "Hook script not found (skipped): $hookPath"
}

if ((-not $uninstallPersistBeforeScript) -and ($hookLeaf -in $uninstallPhases) -and $persistMappings -and $persistMappings.Count -gt 0) {
    Uninstall-PersistDataLinks -Mappings $persistMappings -Log:$true
}

# 安装器类 app 的文件在专属 install.ps1 执行后才解包出来，故禁用必须在脚本之后
if (($hookLeaf -in $installPhases) -and $updaterPatterns -and $updaterPatterns.Count -gt 0) {
    Disable-AppBuiltInUpdater -Patterns $updaterPatterns -Log:$true
}
if (($hookLeaf -in $installPhases) -and $updaterDenyExecPatterns -and $updaterDenyExecPatterns.Count -gt 0) {
    Deny-AppUpdaterExecution -Patterns $updaterDenyExecPatterns -Log:$true
}

if ($hookLeaf -in $shortcutPhases) {
    $extra = @()
    if ($vendorShortcutExtraNames -and $vendorShortcutExtraNames.Count -gt 0) {
        $extra = @($vendorShortcutExtraNames)
    }
    Clear-CurrentAppVendorShortcuts -ExtraNames $extra -Log
}
