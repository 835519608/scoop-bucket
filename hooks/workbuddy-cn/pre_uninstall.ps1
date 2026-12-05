. (Join-Path $PSScriptRoot 'persist.ps1')
. (Join-Path $PSScriptRoot 'versioned.ps1')

# update / uninstall：先停进程；服务在真正 uninstall 时再删，避免每次升级 sc delete
[void](Stop-ScoopService `
        -ServiceName $script:WorkBuddyUpdateServiceName `
        -ProcessNames @('WorkBuddy', 'WorkBuddy-app', 'RepairApp', 'WorkBuddyUpdateService'))

Uninstall-PersistDataLinks -Mappings $persistMappings
