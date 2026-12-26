# LDPlayerSvr 以 LocalSystem 常驻运行，会让 Scoop 更新判定「正在运行进程」而跳过更新；
# 实测模拟器/多开器启动不依赖该常驻服务，故安装后设为手动并停止（需要时由应用/用户自行启动）。
$svc = Get-Service -Name 'LDPlayerSvr' -ErrorAction SilentlyContinue
if ($svc) {
    & sc.exe config 'LDPlayerSvr' start= demand | Out-Null
    [void](Stop-ScoopService -ServiceName 'LDPlayerSvr' -WaitSeconds 10)
}
