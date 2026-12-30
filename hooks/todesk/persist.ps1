$persistMappings = @(
    @{ Label = 'local'; Source = 'LocalAppData/ToDesk'; Target = '$persist_dir/LocalAppData'; EnsureTarget = $true }
    @{ Label = 'programdata'; Source = 'ProgramData/ToDesk'; Target = '$persist_dir/ProgramData'; EnsureTarget = $true }
)

# 自带更新器；config.ini 的 passUpdate/autoupdate 由 install.ps1 写入
$updaterPatterns = @('updater.exe')
