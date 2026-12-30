$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/GHelper'; Target = '$persist_dir/data'; EnsureTarget = $true }
    @{ Label = 'programdata'; Source = 'ProgramData/GHelper'; Target = '$persist_dir/programdata'; EnsureTarget = $true }
)
