$persistMappings = @(
    @{ Label = 'dsh-home'; Source = 'UserProfile/.dsh'; Target = '$persist_dir/dsh-home'; EnsureTarget = $true }
)

$vendorShortcutExtraNames = @('DeepSeekHarness')
$stopProcessNames = @('DeepSeek Harness', 'DeepSeekHarness')
