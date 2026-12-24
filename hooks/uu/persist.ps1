$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/Netease/UU'; Target = '$persist_dir/AppData'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/Netease/UU'; Target = '$persist_dir/LocalAppData'; EnsureTarget = $true }
    @{ Label = 'programdata'; Source = 'ProgramData/Netease/UU'; Target = '$persist_dir/ProgramData'; EnsureTarget = $true }
)

$vendorShortcutExtraNames = @('网易UU', 'UU')
$stopProcessNames = @('uu', 'uu_launcher', 'uu_ball', 'uu_download', 'uu_cloudsyn', 'uu_agent', 'uu_translate')

# 更新器在版本子目录下（如 5266\update.exe）；UU 启动会校验该文件存在，移走会报「运行文件丢失」
# 故保留文件，仅拒绝执行以阻止 UU 自行更新
$updaterDenyExecPatterns = @('*\update.exe')
