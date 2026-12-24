# Inno Setup 6.7 的 {code:...} 动态常量在 innounp 2.72 中不会被求值，解包后部分文件名
# 仍是 {code_GetExeBasename} / {code_GetBinDirApplication*Filename} 等占位符。
# 必须在 create_shims / create_startmenu_shortcuts 之前还原真实文件名（故放在 pre_install）。
# 5.1.0 包根目录仍是无后缀占位符，但 bin 启动器只有 ,1 / ,2 变体：
#   ,1 -> CodeBuddy CN.exe（本清单使用）；,2 -> WorkBuddy Code CN.exe（包内无此程序，清理）。
$renames = @(
    @{ From = '{code_GetExeBasename}'; To = 'CodeBuddy CN.exe' }
    @{ From = '{code_GetExeBasename},1'; To = 'CodeBuddy CN.exe' }
    @{ From = '{code_GetVisualElementsManifest}'; To = 'CodeBuddy CN.VisualElementsManifest.xml' }
    @{ From = 'bin\{code_GetBinDirApplicationCmdFilename}'; To = 'bin\buddycn.cmd' }
    @{ From = 'bin\{code_GetBinDirApplicationCmdFilename},1'; To = 'bin\buddycn.cmd' }
    @{ From = 'bin\{code_GetBinDirApplicationFilename}'; To = 'bin\buddycn' }
    @{ From = 'bin\{code_GetBinDirApplicationFilename},1'; To = 'bin\buddycn' }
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

$obsolete = @(
    '{code_GetExeBasename},2'
    'bin\{code_GetBinDirApplicationCmdFilename},2'
    'bin\{code_GetBinDirApplicationFilename},2'
)
foreach ($rel in $obsolete) {
    $p = Join-Path $dir $rel
    if (Test-Path -LiteralPath $p) {
        Remove-Item -LiteralPath $p -Force
        info "[codebuddy-cn] 清理无对应程序的占位符: $rel"
    }
}

foreach ($required in @('CodeBuddy CN.exe', 'bin\buddycn.cmd')) {
    if (-not (Test-Path -LiteralPath (Join-Path $dir $required))) {
        throw "codebuddy-cn: $required missing after extraction (Inno placeholder rename failed)"
    }
}
