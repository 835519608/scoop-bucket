# WorkBuddy 5.12+ versioned layout helpers (stub + versions\<ver>\WorkBuddy-app.exe)

$script:WorkBuddyUpdateServiceName = 'WorkBuddyUpdateService'

function Test-WorkBuddyVersionedLayout {
    param ([Parameter(Mandatory = $true)][string]$InstallDir)
    $versions = Join-Path $InstallDir 'versions'
    if (-not (Test-Path -LiteralPath $versions)) { return $false }
    return [bool](Get-ChildItem -LiteralPath $versions -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'WorkBuddy-app.exe') } |
            Select-Object -First 1)
}

function Get-WorkBuddyActiveVersionName {
    param ([Parameter(Mandatory = $true)][string]$InstallDir)
    $versions = Join-Path $InstallDir 'versions'
    if (-not (Test-Path -LiteralPath $versions)) { return $null }

    $dirs = @(Get-ChildItem -LiteralPath $versions -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'WorkBuddy-app.exe') })
    if ($dirs.Count -eq 0) { return $null }

    # Prefer version that matches .versioned-layout-complete.json if present
    foreach ($d in $dirs) {
        $marker = Join-Path $d.FullName '.versioned-layout-complete.json'
        if (Test-Path -LiteralPath $marker) {
            try {
                $meta = Get-Content -LiteralPath $marker -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($meta.version -and (Test-Path -LiteralPath (Join-Path $versions $meta.version))) {
                    return [string]$meta.version
                }
            } catch {}
        }
    }

    return ($dirs | Sort-Object Name -Descending | Select-Object -First 1).Name
}

function Write-WorkBuddyActivationRecord {
    <#
    .SYNOPSIS
      Write install-root activation.record (WB-ACTIVATION-1 healthy) so the stub can launch WorkBuddy-app.
    #>
    param (
        [Parameter(Mandatory = $true)][string]$InstallDir,
        [Parameter(Mandatory = $true)][string]$ActiveVersion,
        [int]$Revision = 1,
        [switch]$Log
    )

    if ($ActiveVersion -notmatch '^\d+(\.\d+)+$') {
        throw "workbuddy-cn: invalid activation version '$ActiveVersion'"
    }

    $recordPath = Join-Path $InstallDir 'activation.record'
    # Canonical LF text; trailing newline required (7 lines when split)
    $text = "WB-ACTIVATION-1`n$Revision`nhealthy`n$ActiveVersion`n-`n0`n"
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($recordPath, $text, $utf8NoBom)
    if ($Log) { info "[workbuddy-cn] activation.record -> healthy $ActiveVersion (rev $Revision)" }
}

function Install-WorkBuddyUpdateService {
    param (
        [Parameter(Mandatory = $true)][string]$InstallDir,
        [switch]$Log
    )

    $svcExe = Join-Path $InstallDir 'WorkBuddyUpdateService.exe'
    if (-not (Test-Path -LiteralPath $svcExe)) {
        Write-Warning "[workbuddy-cn] WorkBuddyUpdateService.exe missing under $InstallDir"
        return $false
    }

    Assert-AdminElevation `
        -Reason 'WorkBuddy 5.12+ 需要注册 WorkBuddyUpdateService（版本激活 / 安全更新）。' `
        -InstallHint 'scoop install scoop-bucket/workbuddy-cn'

    # Official installer entry: registers Win32 service using this exe path
    $p = Start-Process -FilePath $svcExe -ArgumentList @('--install') -WorkingDirectory $InstallDir -Wait -PassThru -WindowStyle Hidden
    if ($p.ExitCode -ne 0) {
        Write-Warning "[workbuddy-cn] WorkBuddyUpdateService --install exit=$($p.ExitCode)"
    }

    # Prefer Scoop current junction so upgrades keep a stable BinPath
    # (GetModuleFileName often resolves the version dir through the junction.)
    $svcName = $script:WorkBuddyUpdateServiceName
    $appRoot = Split-Path -Parent $InstallDir
    $leaf = Split-Path -Leaf $InstallDir
    $currentExe = if ($leaf -eq 'current') {
        $svcExe
    } else {
        Join-Path $appRoot 'current\WorkBuddyUpdateService.exe'
    }
    if (-not (Test-Path -LiteralPath $currentExe)) { $currentExe = $svcExe }

    [void](Set-ScoopServiceBinPath `
            -ServiceName $svcName `
            -ExecutablePath $currentExe `
            -Start `
            -Log:$Log)

    $running = (Get-Service -Name $svcName -ErrorAction SilentlyContinue).Status -eq 'Running'
    if ($Log) {
        if ($running) { info "[workbuddy-cn] $svcName Running ($currentExe)" }
        else { Write-Warning "[workbuddy-cn] $svcName not Running after install" }
    }
    return $running
}

function Get-WorkBuddyResolvedInstallDir {
    <#
    .SYNOPSIS
      Resolve Scoop current Junction to the real version directory.
      WorkBuddy 5.12 stub fails when launched via ...\current\WorkBuddy.exe; real path works.
    #>
    param ([Parameter(Mandatory = $true)][string]$InstallDir)

    $item = Get-Item -LiteralPath $InstallDir -Force -ErrorAction Stop
    if ($item.LinkType -and $item.Target) {
        $t = $item.Target
        if ($t -is [array]) { $t = $t[0] }
        return [string]$t
    }
    return $item.FullName
}

function Install-WorkBuddyLauncher {
    <#
    .SYNOPSIS
      Install silent WorkBuddy-Launch.vbs under current\.
      Shortcut/shim stay on the Scoop current Junction; VBS resolves it then starts WorkBuddy.exe (no console).
    #>
    param (
        [Parameter(Mandatory = $true)][string]$InstallDir,
        [switch]$Log
    )

    foreach ($name in @('WorkBuddy-Launch.vbs', 'WorkBuddy-Launch.ps1')) {
        $src = Join-Path $PSScriptRoot $name
        if (-not (Test-Path -LiteralPath $src)) {
            Write-Warning "[workbuddy-cn] launcher template missing: $src"
            return $false
        }
        Copy-Item -LiteralPath $src -Destination (Join-Path $InstallDir $name) -Force
    }
    $dst = Join-Path $InstallDir 'WorkBuddy-Launch.vbs'
    Remove-Item -LiteralPath (Join-Path $InstallDir 'WorkBuddy-Launch.cmd') -Force -ErrorAction SilentlyContinue

    $exeIcon = Join-Path $InstallDir 'WorkBuddy.exe'
    $lnk = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Scoop Apps\WorkBuddy.lnk'
    if (Test-Path -LiteralPath $lnk) {
        # Target the .vbs (wscript = no console). Icon from WorkBuddy.exe.
        Set-ShortcutAppUserModelId `
            -Path $lnk `
            -AppUserModelId 'Tencent.WorkBuddy' `
            -TargetPath $dst `
            -WorkingDirectory $InstallDir `
            -IconLocation $exeIcon `
            -Description 'WorkBuddy (Scoop)'
        if ($Log) { info '[workbuddy-cn] shortcut -> current\WorkBuddy-Launch.vbs (silent)' }
    }

    $scoopRoot = if ($env:SCOOP) { $env:SCOOP } elseif ($scoopdir) { $scoopdir } else { $null }
    if ($scoopRoot) {
        $shimDir = Join-Path $scoopRoot 'shims'
        # Scoop's default shim for .vbs is wrong (bash wrapper). Force a silent wscript shim.
        @(
            '@echo off',
            "wscript.exe //B //Nologo `"$dst`""
        ) -join "`r`n" | Set-Content -LiteralPath (Join-Path $shimDir 'workbuddy-cn.cmd') -Encoding ASCII
        Remove-Item -LiteralPath (Join-Path $shimDir 'workbuddy-cn.shim') -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath (Join-Path $shimDir 'workbuddy-cn.exe') -Force -ErrorAction SilentlyContinue
        # Unix-style shim file without extension (optional leftover)
        $bare = Join-Path $shimDir 'workbuddy-cn'
        if (Test-Path -LiteralPath $bare -PathType Leaf) {
            Remove-Item -LiteralPath $bare -Force -ErrorAction SilentlyContinue
        }
        if ($Log) { info '[workbuddy-cn] shim workbuddy-cn.cmd -> wscript WorkBuddy-Launch.vbs' }
    }

    return $true
}

function Initialize-WorkBuddyVersionedInstall {
    param (
        [Parameter(Mandatory = $true)][string]$InstallDir,
        [switch]$Log
    )

    if (-not (Test-WorkBuddyVersionedLayout -InstallDir $InstallDir)) {
        if ($Log) { info '[workbuddy-cn] flat layout (pre-5.12); skip UpdateService/activation' }
        return $false
    }

    $active = Get-WorkBuddyActiveVersionName -InstallDir $InstallDir
    if (-not $active) {
        throw 'workbuddy-cn: versioned layout found but WorkBuddy-app.exe missing under versions\'
    }

    # activation.record must live beside the stub the OS actually executes (resolved dir)
    $resolved = Get-WorkBuddyResolvedInstallDir -InstallDir $InstallDir
    Write-WorkBuddyActivationRecord -InstallDir $resolved -Log:$Log -ActiveVersion $active
    # Also keep a copy via current if different path string (usually same file through junction)
    if ((Join-Path $InstallDir 'activation.record') -ne (Join-Path $resolved 'activation.record')) {
        Write-WorkBuddyActivationRecord -InstallDir $InstallDir -ActiveVersion $active
    }

    [void](Install-WorkBuddyUpdateService -InstallDir $InstallDir -Log:$Log)
    [void](Install-WorkBuddyLauncher -InstallDir $InstallDir -Log:$Log)
    return $true
}
