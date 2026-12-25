# 安装目录若有 settings\Deskflow.conf，会进入 portable 且 elevate=false（锁屏失效）。
$settingsDir = Join-Path $dir 'settings'
if (Test-Path -LiteralPath $settingsDir) {
    Remove-Item -LiteralPath $settingsDir -Recurse -Force -ErrorAction SilentlyContinue
    info '[deskflow] removed install-dir settings (portable mode)'
}

$daemon = Join-Path $dir 'deskflow-daemon.exe'
[void](Set-ScoopServiceBinPath -ServiceName 'Deskflow' -ExecutablePath $daemon -Start -Log)
[void](Clear-ScoopAppCompatRunAsAdmin -AppDir $dir -Log)
