# 官方 docs/system-changes.md：设置 %APPDATA%\Arke；索引/日志/更新 %LOCALAPPDATA%\Arke
$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/Arke'; Target = '$persist_dir/roaming'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/Arke'; Target = '$persist_dir/local'; EnsureTarget = $true }
)
