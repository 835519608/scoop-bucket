$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/Tencent/WeGame'; Target = '$persist_dir/AppData'; EnsureTarget = $true }
)

$stopProcessNames = @('wegame', 'WeGame', 'rail_proxy', 'rail_service')

$updaterPatterns = @('QtsUpdater\QtsUpdater.exe')
