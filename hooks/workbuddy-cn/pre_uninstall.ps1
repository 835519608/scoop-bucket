. (Join-Path $PSScriptRoot 'versioned.ps1')

# update / uninstall：先停进程；服务在真正 uninstall 时再删，避免每次升级 sc delete
# persist 联接由 hook.ps1 在本脚本之后拆除
[void](Stop-ScoopService `
        -ServiceName $script:WorkBuddyUpdateServiceName `
        -ProcessNames @('WorkBuddy', 'WorkBuddy-app', 'RepairApp', 'WorkBuddyUpdateService'))
