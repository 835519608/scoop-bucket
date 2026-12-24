# 标准 persist 在升级时会把新版安装器生成的 vms 改名为 vms.original；保留 persist 数据即可，清掉副本省空间
$original = Join-Path $dir 'vms.original'
if (Test-Path -LiteralPath $original) {
    Remove-Item -LiteralPath $original -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $original) {
        warn "[ldplayer14] failed to remove $original"
    }
}

# LDPlayerSvr 以 LocalSystem 常驻运行，会让 Scoop 更新判定「正在运行进程」而跳过更新；
# 实测模拟器/多开器启动不依赖该常驻服务，故安装后设为手动并停止（需要时由应用/用户自行启动）。
$svc = Get-Service -Name 'LDPlayerSvr' -ErrorAction SilentlyContinue
if ($svc) {
    & sc.exe config 'LDPlayerSvr' start= demand | Out-Null
    [void](Stop-ScoopService -ServiceName 'LDPlayerSvr' -WaitSeconds 10)
}
