$svcExe = Join-Path $dir 'GameViewer\GameViewerService.exe'
[void](Set-ScoopServiceBinPath -ServiceName 'GameViewerService' -ExecutablePath $svcExe -Arguments '--service' -Start -Log)

$clientExe = Join-Path $dir 'GameViewer\GameViewer.exe'
$configIni = Join-Path $persist_dir 'ProgramData\config.ini'
$autoRun = (Test-Path -LiteralPath $configIni) -and
    [bool]((Get-Content -LiteralPath $configIni -EA SilentlyContinue) -match '(?im)^\s*auto_run\s*=\s*1\s*$')
[void](Repair-ScoopHkcuRunPath -ValueName 'GameViewer' -ExecutablePath $clientExe -ForceWhenTrue:$autoRun -Log)
