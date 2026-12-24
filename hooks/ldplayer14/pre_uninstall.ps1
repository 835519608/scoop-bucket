# 停服务 + 结束应用目录下所有进程（含多开器/驱动辅助进程），否则 Scoop 检测到运行中进程会跳过更新/卸载
[void](Stop-ScoopService -ServiceName 'LDPlayerSvr' -ProcessNames $stopProcessNames -WaitSeconds 15)

$appRoot = Split-Path $dir -Parent
if ($appRoot -and (Test-Path -LiteralPath $appRoot)) {
    Get-Process -ErrorAction SilentlyContinue | Where-Object {
        try { $_.Path -and ($_.Path -like "$appRoot\*") } catch { $false }
    } | ForEach-Object {
        Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Seconds 1
}
