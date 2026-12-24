$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/HBuilder X'; Target = '$persist_dir/roaming'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/HBuilder X'; Target = '$persist_dir/local'; EnsureTarget = $true }
)

# IDE 版本由 scoop update 管理；实际更新器位于 HBuilderX\Updater.exe
$updaterPatterns = @('HBuilderX\Updater.exe')
