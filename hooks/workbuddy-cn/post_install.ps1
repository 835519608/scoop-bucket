. (Join-Path $PSScriptRoot 'versioned.ps1')

# 5.12+：stub 依赖 activation.record + WorkBuddyUpdateService；Scoop 解压不会自动完成
[void](Initialize-WorkBuddyVersionedInstall -InstallDir $dir -Log)
