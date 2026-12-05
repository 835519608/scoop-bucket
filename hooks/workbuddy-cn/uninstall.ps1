. (Join-Path $PSScriptRoot 'versioned.ps1')

if (-not (Test-AdminElevationOrWarn 'workbuddy-cn 卸载清理 UpdateService 需要管理员权限，已跳过服务删除。')) {
    return
}

$svcExe = Join-Path $dir 'WorkBuddyUpdateService.exe'
if (Test-Path -LiteralPath $svcExe) {
    Start-Process -FilePath $svcExe -ArgumentList @('--uninstall') -WorkingDirectory $dir -Wait -WindowStyle Hidden -ErrorAction SilentlyContinue | Out-Null
}

[void](Remove-ScoopService `
        -ServiceName $script:WorkBuddyUpdateServiceName `
        -ProcessNames @('WorkBuddy', 'WorkBuddy-app', 'RepairApp', 'WorkBuddyUpdateService') `
        -Log)
