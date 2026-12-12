# 官方：%APPDATA%\dev.argus.taskmanager、%LOCALAPPDATA%\dev.argus.taskmanager
$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/dev.argus.taskmanager'; Target = '$persist_dir/roaming'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/dev.argus.taskmanager'; Target = '$persist_dir/local'; EnsureTarget = $true }
)
