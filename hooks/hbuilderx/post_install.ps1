# 对齐 sdoog：不 persist plugins。Scoop 的 persist=plugins 会在升级后继续挂旧插件，
# about / peer 插件版本错乱（弹「不匹配」或假更新）。若仍是旧 Junction，拆掉并恢复本版自带插件。
$plugins = Join-Path $dir 'plugins'
$item = Get-Item -LiteralPath $plugins -Force -ErrorAction SilentlyContinue
if ($item -and $item.LinkType) {
    $stock = $null
    foreach ($c in @(
            (Join-Path $dir 'plugins.original')
            (Join-Path $dir 'HBuilderX\plugins')
        )) {
        if ((Test-Path -LiteralPath $c) -and (Test-Path -LiteralPath (Join-Path $c 'about\package.json'))) {
            $stock = $c
            break
        }
    }
    Remove-DirectoryLink -LinkPath $plugins -Log
    if ($stock) {
        Copy-Item -LiteralPath $stock -Destination $plugins -Recurse -Force
        info '[hbuilderx] restored stock plugins (was persist junction)'
    }
}

# IDE 版本由 scoop update 管理。
Remove-Item (Join-Path $dir 'Updater.exe') -Force -ErrorAction SilentlyContinue
