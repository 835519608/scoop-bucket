# Redirect default C: user-data folders into Scoop persist
. (Join-Path $PSScriptRoot 'persist.ps1')
Install-PersistDataLinks -Mappings $persistMappings -Log:$true

# URL Protocol / App Paths for dingtalk://
# Native registry cmdlets only: no reg.exe dependency (reg.exe is blocked in restricted/sandboxed shells)
$scope = if ($global) { 'HKLM:' } else { 'HKCU:' }
$scheme = Join-Path $dir 'DingtalkScheme.exe'
$launcher = Join-Path $dir 'DingTalkLauncher.exe'

function Initialize-RegKey([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
    $Path
}

function Set-RegDefault([string]$Path, [string]$Value) {
    Set-Item -LiteralPath (Initialize-RegKey $Path) -Value $Value
}

function Set-RegString([string]$Path, [string]$Name, [string]$Value) {
    $key = Initialize-RegKey $Path
    New-ItemProperty -LiteralPath $key -Name $Name -Value $Value -PropertyType String -Force | Out-Null
}

$dingtalk = "$scope\SOFTWARE\Classes\dingtalk"
$dingtalkscheme = "$scope\SOFTWARE\Classes\dingtalkscheme"
$appPaths = "$scope\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\DingTalk.exe"
$command = '"' + $scheme + '" %1'

Set-RegDefault $dingtalk ''
Set-RegString $dingtalk 'URL Protocol' ''
Set-RegDefault "$dingtalk\Shell\Open\Command" $command

Set-RegDefault $dingtalkscheme ''
Set-RegString $dingtalkscheme 'URL Protocol' ''
Set-RegDefault "$dingtalkscheme\Shell\Open\Command" $command

Set-RegDefault $appPaths $launcher
Set-RegString $appPaths 'path' $dir

$package = Initialize-RegKey 'HKCU:\SOFTWARE\DingTalk\Package'
New-ItemProperty -LiteralPath $package -Name 'auto_start' -Value 0 -PropertyType DWord -Force | Out-Null
Set-RegString 'HKCU:\SOFTWARE\DingTalk\Scheme' 'DingTalk' $scheme
