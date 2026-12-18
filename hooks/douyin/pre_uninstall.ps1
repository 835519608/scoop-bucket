Get-Process -Name 'douyin', 'douyin_guard', 'douyin_tray', 'douyin_widget', 'push_detect' -ErrorAction SilentlyContinue |
    Stop-Process -Force -ErrorAction SilentlyContinue

. (Join-Path $PSScriptRoot 'persist.ps1')
Uninstall-PersistDataLinks -Mappings $persistMappings -Log:$true
