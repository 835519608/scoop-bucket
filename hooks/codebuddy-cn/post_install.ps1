# CodeBuddy CN：VS Code portable 初始化（persist 由 hook.ps1 自动处理）
Initialize-VscodePortableData `
    -ProfileDir (Join-Path $env:USERPROFILE '.codebuddycn') `
    -RoamingAppData (Join-Path $env:APPDATA 'CodeBuddy CN') `
    -ExtensionsPathPattern '(?<=codebuddycn(/|\\)).*?(?=(/|\\)data(/|\\)extensions)'
