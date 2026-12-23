# 管理员已在 pre_install 断言；此处只跑 msiexec。
$msi = Get-ChildItem -LiteralPath $dir -Filter '*.msi' -File -ErrorAction SilentlyContinue |
    Select-Object -First 1
if (-not $msi) { throw 'deskflow: setup.msi not found in $dir' }

# WiX 属性名是 INSTALL_ROOT（不是 INSTALLDIR）；末尾反斜杠避免路径拼接错误。
$root = $dir.TrimEnd('\') + '\'
$log = Join-Path $env:TEMP 'scoop-deskflow-msi.log'
$p = Start-Process -FilePath 'msiexec.exe' -ArgumentList @(
    '/i', "`"$($msi.FullName)`""
    '/qn'
    '/norestart'
    "INSTALL_ROOT=`"$root`""
    "/l*v `"$log`""
) -Wait -PassThru
if ($p.ExitCode -notin 0, 3010) {
    throw "deskflow: msiexec failed exit=$($p.ExitCode) (log: $log)"
}

Remove-Item -LiteralPath $msi.FullName -Force -ErrorAction SilentlyContinue
