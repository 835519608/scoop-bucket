if (-not (Test-AdminElevationOrWarn 'ldplayer14 卸载清理需要管理员权限，已跳过服务/驱动清理。')) { return }

$appRoot = Split-Path $dir -Parent

# 先拆 vms 联接，避免 Scoop 递归删除 $dir 时跟随到 persist（AppData/Documents 联接由 hook 处理）
Remove-DirectoryLink -LinkPath (Join-Path $dir 'vms') -Log

# 特殊停进程/服务；不使用官方 dnuninst.exe：实测 -silence 会卡在后台并残留服务与注册表
[void](Stop-ScoopService -ServiceName 'LDPlayerSvr' -ProcessNames $stopProcessNames -WaitSeconds 10)
if ($appRoot -and (Test-Path -LiteralPath $appRoot)) {
    Get-Process -ErrorAction SilentlyContinue | Where-Object {
        try { $_.Path -and ($_.Path -like "$appRoot\*") } catch { $false }
    } | ForEach-Object {
        Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Seconds 1
}

# 多开器安装在 $dir 的同级目录（Scoop 应用目录内），不随版本目录自动删除
$multiDir = Join-Path $appRoot 'ldmutiplayer'
if (Test-Path -LiteralPath $multiDir) {
    Remove-Item -LiteralPath $multiDir -Recurse -Force -ErrorAction SilentlyContinue
}

# 系统服务与固定驱动目录（安装器固定写到 C:\Program Files\ldplayer9box）
[void](Remove-ScoopService -ServiceName 'LDPlayerSvr' -ProcessNames $stopProcessNames -Log)
[void](Remove-ScoopService -ServiceName 'Ld9BoxSup' -Log)
$svcList = @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object {
        $_.PathName -and (($_.PathName -like '*\ldplayer9box\*') -or ($appRoot -and ($_.PathName -like "$appRoot\*")))
    })
foreach ($svc in $svcList) {
    [void](Remove-ScoopService -ServiceName $svc.Name -Log)
}

$driverDir = Join-Path $env:ProgramFiles 'ldplayer9box'
for ($i = 0; $i -lt 5 -and (Test-Path -LiteralPath $driverDir); $i++) {
    Remove-Item -LiteralPath $driverDir -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $driverDir) { Start-Sleep -Seconds 1 }
}
if (Test-Path -LiteralPath $driverDir) {
    warn "[ldplayer14] 无法完全删除 $driverDir（可能需重启后清理）"
}

# 注册表只清本版本/多开器键，保留可能同时安装的雷电 9
foreach ($k in @(
        'HKLM:\SOFTWARE\leidian\ldplayer14'
        'HKCU:\SOFTWARE\leidian\ldplayer14'
        'HKCU:\SOFTWARE\leidian\ldmultiplay'
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\leidian14'
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\leidian14'
    )) {
    if (Test-Path -Path $k) {
        Remove-Item -Path $k -Recurse -Force -ErrorAction SilentlyContinue
    }
}
foreach ($parent in @('HKLM:\SOFTWARE\leidian', 'HKCU:\SOFTWARE\leidian')) {
    if ((Test-Path -Path $parent) -and -not (Get-ChildItem -Path $parent -ErrorAction SilentlyContinue)) {
        Remove-Item -Path $parent -Force -ErrorAction SilentlyContinue
    }
}

# VBox 运行时配置/日志目录（首次启动模拟器时生成）
$ldVbox = Join-Path $env:USERPROFILE '.Ld9VirtualBox'
if (Test-RealDirectory -Path $ldVbox) {
    Remove-Item -LiteralPath $ldVbox -Recurse -Force -ErrorAction SilentlyContinue
}

# 临时历史目录（非持久数据）
$tempHistory = Join-Path $env:TEMP 'leidian'
if (Test-RealDirectory -Path $tempHistory) {
    Remove-Item -LiteralPath $tempHistory -Recurse -Force -ErrorAction SilentlyContinue
}
