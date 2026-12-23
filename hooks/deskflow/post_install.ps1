# 安装目录若存在 settings\Deskflow.conf，Deskflow 会进入 portable 模式并默认 elevate=false（锁屏失效）。
$portableConf = Join-Path $dir 'settings\Deskflow.conf'
if (Test-Path -LiteralPath $portableConf) {
    $legacy = Join-Path $persist_dir 'legacy-portable-settings'
    Ensure-FolderExists -Path $legacy
    Copy-Item -LiteralPath (Join-Path $dir 'settings') -Destination (Join-Path $legacy 'settings') -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $dir 'settings') -Recurse -Force -ErrorAction SilentlyContinue
    info '[deskflow] removed install-dir settings (was portable mode)'
}

# 从旧 extras portable persist 迁一次用户配置到 AppData（若目标尚无 conf）。
$oldConf = Join-Path $persist_dir 'settings\Deskflow.conf'
$newConf = Join-Path $persist_dir 'AppData\Deskflow.conf'
if ((Test-Path -LiteralPath $oldConf) -and -not (Test-Path -LiteralPath $newConf)) {
    Ensure-FolderExists -Path (Split-Path $newConf -Parent)
    Copy-Item -LiteralPath $oldConf -Destination $newConf -Force
    # MSI 默认 elevate=true；若旧 conf 写了 elevate=false 则改掉
    $text = Get-Content -LiteralPath $newConf -Raw -ErrorAction SilentlyContinue
    if ($text -match '(?m)^\s*elevate\s*=\s*false\s*$') {
        $text = $text -replace '(?m)^\s*elevate\s*=\s*false\s*$', 'elevate=true'
        Set-Content -LiteralPath $newConf -Value $text -Encoding UTF8 -NoNewline
    }
    info '[deskflow] migrated portable Deskflow.conf -> AppData'
}

# 服务 BinPath 指到本版（升级后版本目录会变）。
$daemon = Join-Path $dir 'deskflow-daemon.exe'
[void](Set-ScoopServiceBinPath -ServiceName 'Deskflow' -ExecutablePath $daemon -Start -Log)

# Limited 任务 + RUNASADMIN 会干扰；锁屏靠系统服务，不靠提权 GUI。
[void](Clear-ScoopAppCompatRunAsAdmin -AppDir $dir -Log)
$task = Get-ScheduledTask -TaskName 'Deskflow' -ErrorAction SilentlyContinue
if ($task -and $task.Actions -and ($task.Actions | Where-Object { $_.Execute -match 'deskflow\.exe$' })) {
    # 仅当任务是启动 GUI 的登录任务时注销，避免与服务同名混淆时误删（任务与服务命名空间分离，可安全卸 GUI 任务）
    try {
        Unregister-ScheduledTask -TaskName 'Deskflow' -Confirm:$false -ErrorAction Stop
        info '[deskflow] removed logon Scheduled Task (GUI); service remains'
    } catch {
        Write-Warning "[deskflow] could not remove Scheduled Task: $($_.Exception.Message)"
    }
}
