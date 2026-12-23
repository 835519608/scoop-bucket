# MSIX 包内路径为 OPC/AppX 百分号编码（如 %40 -> @），解压后需还原真实文件名。
# 子项先于父项重命名，保证父目录改名时子项路径仍有效。
Get-ChildItem -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue |
    Where-Object { -not ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) } |
    Sort-Object { $_.FullName.Length } -Descending |
    ForEach-Object {
        $decodedName = [uri]::UnescapeDataString($_.Name)
        if ($decodedName -ne $_.Name) {
            try {
                Rename-Item -LiteralPath $_.FullName -NewName $decodedName -ErrorAction Stop
            } catch {
                warn "[chatgpt] 无法解码文件名 $($_.FullName): $_"
            }
        }
    }
