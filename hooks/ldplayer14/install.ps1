Assert-AdminElevation -Reason 'ldplayer14（雷电模拟器 14）安装需要管理员 PowerShell（虚拟化驱动 / 系统服务）。' -InstallHint 'scoop install scoop-bucket/ldplayer14'

$installer = Get-ChildItem -LiteralPath $dir -Filter 'ldinst_*.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $installer) {
    $installer = Get-ChildItem -LiteralPath $dir -Filter '*.exe' -File -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 1
}
if (-not $installer) { throw 'ldplayer14: installer not found in $dir' }

$target = $dir.TrimEnd('\')
$p = Start-Process -FilePath $installer.FullName -ArgumentList @(
    '-silence'
    '--path14'
    "`"$target`""
) -Wait -PassThru
if ($p.ExitCode -ne 0) {
    throw "ldplayer14: installer exited with code $($p.ExitCode)"
}

$dnplayer = Join-Path $target 'dnplayer.exe'
for ($i = 0; $i -lt 30 -and -not (Test-Path -LiteralPath $dnplayer); $i++) {
    Start-Sleep -Seconds 1
}
if (-not (Test-Path -LiteralPath $dnplayer)) {
    throw 'ldplayer14: dnplayer.exe not found after installation'
}

Remove-Item -LiteralPath $installer.FullName -Force -ErrorAction SilentlyContinue
