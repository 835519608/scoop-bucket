$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/Cursor'; Target = '$persist_dir/roaming'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/Cursor'; Target = '$persist_dir/local'; EnsureTarget = $true }
    @{ Label = 'profile'; Source = 'UserProfile/.cursor'; Target = '$persist_dir/.cursor'; EnsureTarget = $true }
    @{ Label = 'compile-cache'; Source = 'LocalAppData/cursor-compile-cache'; Target = '$persist_dir/cursor-compile-cache'; EnsureTarget = $true }
    @{ Label = 'cursor-agent'; Source = 'LocalAppData/cursor-agent'; Target = '$persist_dir/cursor-agent'; EnsureTarget = $true }
)

$vendorShortcutExtraNames = @('Grok Build', 'Cursor')
