# URL Protocol / App Paths for dingtalk://（persist 由 hook.ps1 自动处理）
# Native registry cmdlets only: no reg.exe dependency (reg.exe is blocked in restricted/sandboxed shells)
$scope = if ($global) { 'HKLM:' } else { 'HKCU:' }
$scheme = Join-Path $dir 'DingtalkScheme.exe'
$launcher = Join-Path $dir 'DingTalkLauncher.exe'

$dingtalk = "$scope\SOFTWARE\Classes\dingtalk"
$dingtalkscheme = "$scope\SOFTWARE\Classes\dingtalkscheme"
$appPaths = "$scope\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\DingTalk.exe"
$command = '"' + $scheme + '" %1'

Set-ScoopRegDefault -Path $dingtalk -Value ''
Set-ScoopRegString -Path $dingtalk -Name 'URL Protocol' -Value ''
Set-ScoopRegDefault -Path "$dingtalk\Shell\Open\Command" -Value $command

Set-ScoopRegDefault -Path $dingtalkscheme -Value ''
Set-ScoopRegString -Path $dingtalkscheme -Name 'URL Protocol' -Value ''
Set-ScoopRegDefault -Path "$dingtalkscheme\Shell\Open\Command" -Value $command

Set-ScoopRegDefault -Path $appPaths -Value $launcher
Set-ScoopRegString -Path $appPaths -Name 'path' -Value $dir

$package = Ensure-ScoopRegKey -Path 'HKCU:\SOFTWARE\DingTalk\Package'
if ($null -eq (Get-ItemProperty -LiteralPath $package -Name 'auto_start' -ErrorAction SilentlyContinue).auto_start) {
    New-ItemProperty -LiteralPath $package -Name 'auto_start' -Value 0 -PropertyType DWord -Force | Out-Null
}
Set-ScoopRegString -Path 'HKCU:\SOFTWARE\DingTalk\Scheme' -Name 'DingTalk' -Value $scheme
