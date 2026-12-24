$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/Netease/UU'; Target = '$persist_dir/AppData'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/Netease/UU'; Target = '$persist_dir/LocalAppData'; EnsureTarget = $true }
    @{ Label = 'programdata'; Source = 'ProgramData/Netease/UU'; Target = '$persist_dir/ProgramData'; EnsureTarget = $true }
)

$vendorShortcutExtraNames = @('网易UU', 'UU')
$stopProcessNames = @('uu', 'uu_launcher', 'uu_ball', 'uu_download', 'uu_cloudsyn', 'uu_agent', 'uu_translate')

# 更新器在版本子目录下（如 5265\update.exe）
$updaterPatterns = @('*\update.exe')
