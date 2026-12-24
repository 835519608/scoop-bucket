# 路径依据 crates/cccc-core/src/home.rs：默认 %USERPROFILE%\.cccc（CCCC_HOME 可覆盖）
$persistMappings = @(
    @{ Label = 'home'; Source = 'UserProfile/.cccc'; Target = '$persist_dir/.cccc'; EnsureTarget = $true }
)
