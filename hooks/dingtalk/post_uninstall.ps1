# 仅清理协议/App Paths；persist 数据默认保留（scoop uninstall -p 才会删 persist）
# 使用 .NET Registry API，不依赖 reg.exe
$hive = if ($global) { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
foreach ($sub in @(
        'SOFTWARE\Classes\dingtalk',
        'SOFTWARE\Classes\dingtalkscheme',
        'SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\DingTalk.exe'
    )) {
    try { $hive.DeleteSubKeyTree($sub, $false) } catch { }
}
if ($cmd -eq 'uninstall') {
    try { [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKeyTree('SOFTWARE\DingTalk', $false) } catch { }
}
