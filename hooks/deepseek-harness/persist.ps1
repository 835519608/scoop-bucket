$persistMappings = @(
    @{ Label = 'dsh-home'; Source = 'UserProfile/.dsh'; Target = '$persist_dir/dsh-home'; EnsureTarget = $true }
    @{ Label = 'roaming'; Source = 'AppData/@deepseek-ai'; Target = '$persist_dir/roaming'; EnsureTarget = $true }
)

$vendorShortcutExtraNames = @('DeepSeekHarness')
$stopProcessNames = @('DeepSeek Harness', 'DeepSeekHarness')

# electron-updater 配置：移走以免绕过 Scoop 自行更新
$updaterPatterns = @('resources\app-update.yml')
