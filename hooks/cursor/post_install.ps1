# Grok Build（原 Cursor）：VS Code portable 初始化（persist 由 hook.ps1 自动处理；磁盘目录仍为 Cursor / .cursor）
Initialize-VscodePortableData `
    -ProfileDir (Join-Path $env:USERPROFILE '.cursor') `
    -RoamingAppData (Join-Path $env:APPDATA 'Cursor') `
    -ExtensionsPathPattern '(?<=cursor(/|\\)).*?(?=(/|\\)data(/|\\)extensions)'
