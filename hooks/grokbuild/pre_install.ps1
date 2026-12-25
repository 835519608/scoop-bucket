# 从旧 cursor 应用名或外部 Cursor 安装迁移持久化数据（官方内部目录仍为 Cursor / .cursor）
if ($persist_dir) {
    $oldPersist = Join-Path (Split-Path $persist_dir -Parent) 'cursor'
    if ((Test-Path -LiteralPath $oldPersist) -and -not (Test-Path -LiteralPath $persist_dir)) {
        Move-Item -LiteralPath $oldPersist -Destination $persist_dir
        info "[grokbuild] Migrated persist: $oldPersist -> $persist_dir"
    }
    foreach ($pair in @(
        @{ Source = (Join-Path $env:APPDATA 'Cursor'); Target = (Join-Path $persist_dir 'roaming') }
        @{ Source = (Join-Path $env:USERPROFILE '.cursor'); Target = (Join-Path $persist_dir '.cursor') }
    )) {
        $srcItem = Get-Item -LiteralPath $pair.Source -Force -ErrorAction SilentlyContinue
        if ($srcItem -and $srcItem.LinkType -and (Test-Path -LiteralPath $pair.Source)) {
            Ensure-FolderExists -Path $pair.Target
            $copied = $false
            foreach ($entry in (Get-ChildItem -LiteralPath $pair.Source -Force -ErrorAction SilentlyContinue)) {
                $dest = Join-Path $pair.Target $entry.Name
                if (-not (Test-Path -LiteralPath $dest)) {
                    Copy-Item -LiteralPath $entry.FullName -Destination $dest -Recurse -Force -ErrorAction SilentlyContinue
                    $copied = $true
                }
            }
            if ($copied) { info "[grokbuild] Migrated data: $($pair.Source) -> $($pair.Target)" }
        }
    }
}
