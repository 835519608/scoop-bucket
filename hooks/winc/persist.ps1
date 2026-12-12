# 便携 ZIP 主数据在程序旁 data/（manifest persist）；无 data 时官方回落到 %APPDATA%\winc。
# 若曾用过安装版/非便携，把 AppData 迁入 persist/data，并保持联接兜底。
$persistMappings = @(
    @{ Label = 'appdata'; Source = 'AppData/winc'; Target = '$persist_dir/data'; EnsureTarget = $true }
)
