# WinShun 主数据由 Scoop persist=data；此处仅卸载停进程。
$persistMappings = @()
$stopProcessNames = @(
    'WinShun', 'WinShunSearch', 'WinShunUpdate', 'WinShunService',
    'WinShunPluginHost', 'WinShunExtract', 'WinShunMcp'
)

$updaterPatterns = @('WinShunUpdate.exe')
