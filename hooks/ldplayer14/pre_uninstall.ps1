# 停服务 + 结束应用目录下所有进程（含多开器/驱动辅助进程），否则 Scoop 检测到运行中进程会跳过更新/卸载
[void](Stop-ScoopService -ServiceName 'LDPlayerSvr' -ProcessNames $stopProcessNames -WaitSeconds 15)

$appRoot = Split-Path $dir -Parent
[void](Stop-ScoopAppProcessesUnderPath -Root $appRoot)
