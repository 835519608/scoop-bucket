# Flutter path_provider：支持目录在 Roaming，缓存在 Local（非真正便携）。
$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/com.follow/clash'; Target = '$persist_dir/AppData'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/com.follow/clash'; Target = '$persist_dir/LocalAppData'; EnsureTarget = $true }
)

$stopProcessNames = @('FlClash', 'FlClashCore', 'ClashCore')
$vendorShortcutExtraNames = @('FlClash')
