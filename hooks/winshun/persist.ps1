# WinShun 主数据由 Scoop persist=data。服务程序留在 Program Files（SYSTEM 服务不能指到用户可写目录）。
# ProgramData 只有 service.log，联到 persist。
$persistMappings = @(
    @{ Label = 'programdata'; Source = 'ProgramData/WinShun'; Target = '$persist_dir/ProgramData'; EnsureTarget = $true }
)
$stopProcessNames = @(
    'WinShun', 'WinShunSearch', 'WinShunUpdate', 'WinShunService',
    'WinShunPluginHost', 'WinShunExtract', 'WinShunMcp'
)

$updaterPatterns = @('WinShunUpdate.exe')
