# Grok Build（原 Cursor）：VS Code portable 初始化（persist 由 hook.ps1 自动处理；官方内部目录仍为 .cursor / %APPDATA%\Cursor）
Initialize-VscodePortableData `
    -ProfileDir (Join-Path $env:USERPROFILE '.cursor') `
    -RoamingAppData (Join-Path $env:APPDATA 'Cursor')
