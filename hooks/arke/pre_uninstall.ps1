# 先让 Arke 清系统改动（此时 AppData 联接仍在，便于读 folder-handler-backup 等），再拆联接。
# 始终 --keep-settings：数据生命周期由 Scoop persist / --purge 管，避免删穿 Junction。
if ($cmd -eq 'uninstall') {
    $arkeArgs = @('--uninstall', '--quiet', '--keep-settings')
    $scope = if ($global) { ' --global' } else { '' }
    $retry = "scoop uninstall arke$scope"
    if ($purge) { $retry += ' --purge' }
    $arke = Start-Process "$dir\arke.exe" -ArgumentList $arkeArgs -Wait -PassThru
    if ($arke.ExitCode -ne 0) {
        warn 'Arke could not undo everything it set up (for example the search service, if its administrator prompt was declined).'
        warn "To finish, run 'scoop install arke$scope', then '$retry' again."
    }
}

. (Join-Path $PSScriptRoot 'persist.ps1')
Uninstall-PersistDataLinks -Mappings $persistMappings -Log:$true
