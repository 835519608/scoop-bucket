# 安装目录若有 settings\Deskflow.conf，会进入 portable 且 elevate=false（锁屏失效）。
$settingsDir = Join-Path $dir 'settings'
if (Test-Path -LiteralPath $settingsDir) {
    Remove-Item -LiteralPath $settingsDir -Recurse -Force -ErrorAction SilentlyContinue
    info '[deskflow] removed install-dir settings (portable mode)'
}

# 旧 extras portable persist → AppData（仅当目标尚无 conf）
$oldConf = Join-Path $persist_dir 'settings\Deskflow.conf'
$newConf = Join-Path $persist_dir 'AppData\Deskflow.conf'
if ((Test-Path -LiteralPath $oldConf) -and -not (Test-Path -LiteralPath $newConf)) {
    Ensure-FolderExists -Path (Split-Path $newConf -Parent)
    Copy-Item -LiteralPath $oldConf -Destination $newConf -Force
    $text = Get-Content -LiteralPath $newConf -Raw -ErrorAction SilentlyContinue
    if ($text -match '(?m)^\s*elevate\s*=\s*false\s*$') {
        ($text -replace '(?m)^\s*elevate\s*=\s*false\s*$', 'elevate=true') |
            Set-Content -LiteralPath $newConf -Encoding UTF8 -NoNewline
    }
    info '[deskflow] migrated portable Deskflow.conf -> AppData'
}

$daemon = Join-Path $dir 'deskflow-daemon.exe'
[void](Set-ScoopServiceBinPath -ServiceName 'Deskflow' -ExecutablePath $daemon -Start -Log)
[void](Clear-ScoopAppCompatRunAsAdmin -AppDir $dir -Log)
