Stop-ScoopAppProcesses -ProcessNames @('DeepSeek Harness', 'DeepSeekHarness')

. (Join-Path $PSScriptRoot 'persist.ps1')
Uninstall-PersistDataLinks -Mappings $persistMappings -Log:$true

Clear-CurrentAppVendorShortcuts -ExtraNames @('DeepSeekHarness') -Log
