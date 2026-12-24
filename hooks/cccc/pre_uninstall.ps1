# 升级/卸载前先用旧版本的官方命令正常停止 daemon（释放 .cccc\daemon 锁与状态），
# 再兜底结束残留 cccc 进程；persist 联接由 hook.ps1 在本脚本之后拆除。
# 注意：Scoop update 会在 pre_uninstall 前检查活动进程，daemon 运行时需先手动执行 cccc daemon stop。
$exe = Join-Path $dir 'cccc.exe'
if (Test-Path -LiteralPath $exe) {
    try {
        & $exe daemon stop 2>$null | Out-Null
    } catch {}
}
for ($i = 0; $i -lt 30; $i++) {
    if (-not (Get-Process -Name 'cccc' -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Seconds 1
}
Stop-ScoopAppProcesses -ProcessNames @('cccc')
