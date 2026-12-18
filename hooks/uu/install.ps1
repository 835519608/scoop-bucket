Assert-AdminElevation -Reason 'uu（UU加速器）安装需要管理员 PowerShell（驱动 / WFP）。' -InstallHint 'scoop install scoop-bucket/uu'

$installer = Get-ChildItem "$dir\*.exe" -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '^UU-|^uu' -or $_.Name -eq 'dl.exe' -or $_.Length -gt 1MB } |
    Select-Object -First 1
if (-not $installer) {
    $installer = Get-ChildItem "$dir\*" -File | Sort-Object Length -Descending | Select-Object -First 1
}
if (-not $installer) { throw 'uu: installer not found in $dir' }

# DuiLib 静默参数：install_createshortcut/install_autorun 取 0，尽量不让安装器建图标
Start-Process -FilePath $installer.FullName -ArgumentList @(
    '/silent'
    "/install_path `"$dir`""
    '/install_createshortcut'
    '0'
    '/install_autorun'
    '0'
    '/no_launch_uu'
) -Wait

# Drop leftover setup payload if installer left a copy beside the app tree
Get-ChildItem "$dir\UU-*.exe" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue

Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'NeteaseGacc' -Force -ErrorAction SilentlyContinue
