# Helper 服务可能卡住 scoop 卸载；有则提示（需管理员手动停删）。
if (-not (Get-Service -Name 'FlClashHelperService' -ErrorAction SilentlyContinue)) { return }
Write-Host "`nDetected 'FlClashHelperService'; it may block scoop uninstall/cleanup." -ForegroundColor DarkYellow
Write-Host "If stuck, open the updated app first, or run as admin:" -ForegroundColor DarkYellow
Write-Host "sc.exe stop FlClashHelperService | Out-Null; sc.exe delete FlClashHelperService | Out-Null" -ForegroundColor DarkYellow
