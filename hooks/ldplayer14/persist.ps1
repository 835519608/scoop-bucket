$documentsDir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'leidian14'
$persistMappings = @(
    @{ Label = 'roaming'; Source = 'AppData/leidian14'; Target = '$persist_dir/AppData/leidian14'; EnsureTarget = $true }
    @{ Label = 'changzhi2'; Source = 'AppData/changzhi2'; Target = '$persist_dir/AppData/changzhi2'; EnsureTarget = $true }
    @{ Label = 'documents'; Source = $documentsDir; Target = '$persist_dir/Documents'; EnsureTarget = $true }
    @{ Label = 'vbox'; Source = 'UserProfile/.Ld9VirtualBox'; Target = '$persist_dir/Ld9VirtualBox'; EnsureTarget = $true }
)

$vendorShortcutExtraNames = @('雷电模拟器14', '雷电模拟器', 'LDPlayer', 'LDPlayer 14', '雷电多开器', 'LDMultiPlayer')
$stopProcessNames = @(
    'dnplayer', 'dnconsole', 'ldconsole', 'dnmultiplayer', 'dnmultiplayerex',
    'dnuninst', 'dnrepairer', 'ldplayerhelper', 'ldplayerpartner', 'ldplayerservice',
    'LdVBoxSVC', 'Ld9BoxSVC', 'Ld9BoxHeadless', 'ldremote', 'ldremoteuninst'
)
