# MSI 非 portable：用户配置 AppData\Deskflow，系统/守护 ProgramData\Deskflow。
$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/Deskflow'; Target = '$persist_dir/AppData'; EnsureTarget = $true }
    @{ Label = 'programdata'; Source = 'ProgramData/Deskflow'; Target = '$persist_dir/ProgramData'; EnsureTarget = $true }
)

$stopProcessNames = @('deskflow', 'deskflow-core', 'deskflow-daemon')
$vendorShortcutExtraNames = @('Deskflow')
