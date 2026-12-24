# Inno Setup 6.7 的 {code:...} 动态常量在 innounp 2.72 中不会被求值，解包后部分文件名
# 仍是 {code_GetExeBasename} / {code_GetBinDirApplication*Filename} 等占位符。
# 必须在 create_shims / create_startmenu_shortcuts 之前还原真实文件名（故放在 pre_install）。
$renames = @(
    @{ From = '{code_GetExeBasename}'; To = 'CodeBuddy CN.exe' }
    @{ From = '{code_GetVisualElementsManifest}'; To = 'CodeBuddy CN.VisualElementsManifest.xml' }
    @{ From = 'bin\{code_GetBinDirApplicationCmdFilename}'; To = 'bin\buddycn.cmd' }
    @{ From = 'bin\{code_GetBinDirApplicationFilename}'; To = 'bin\buddycn' }
)
foreach ($r in $renames) {
    $src = Join-Path $dir $r.From
    if (-not (Test-Path -LiteralPath $src)) { continue }
    $dst = Join-Path $dir $r.To
    $parent = Split-Path -Path $dst -Parent
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -Path $parent -ItemType Directory -Force | Out-Null
    }
    Move-Item -LiteralPath $src -Destination $dst -Force
    info "[codebuddy-cn] 还原 innounp 未解析占位符: $($r.From) -> $($r.To)"
}

if (-not (Test-Path -LiteralPath (Join-Path $dir 'CodeBuddy CN.exe'))) {
    throw 'codebuddy-cn: CodeBuddy CN.exe missing after extraction (Inno placeholder rename failed)'
}
