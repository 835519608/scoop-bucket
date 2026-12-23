# Scoop 会把 *.msi 当归档解压；用 setup.msi_ 绕过，再改回给 msiexec。
$msi_ = Join-Path $dir 'setup.msi_'
$msi = Join-Path $dir 'setup.msi'
if (-not (Test-Path -LiteralPath $msi_)) { throw "deskflow: setup.msi_ not found in $dir" }
Move-Item -LiteralPath $msi_ -Destination $msi -Force

# WiX 属性是 INSTALL_ROOT（不是 INSTALLDIR）；末尾反斜杠。
$root = $dir.TrimEnd('\') + '\'
$log = Join-Path $env:TEMP 'scoop-deskflow-msi.log'
$p = Start-Process -FilePath 'msiexec.exe' -ArgumentList @(
    '/i', "`"$msi`""
    '/qn'
    '/norestart'
    "INSTALL_ROOT=`"$root`""
    "/l*v `"$log`""
) -Wait -PassThru
if ($p.ExitCode -notin 0, 3010) {
    throw "deskflow: msiexec failed exit=$($p.ExitCode) (log: $log)"
}

Remove-Item -LiteralPath $msi -Force -ErrorAction SilentlyContinue
