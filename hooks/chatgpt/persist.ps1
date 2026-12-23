# ChatGPT 桌面端（OpenAI.Codex MSIX）：主数据在 %USERPROFILE%\.codex，
# 运行时（bin / runtimes，约 600 MB）在 %LOCALAPPDATA%\OpenAI\Codex → 均联到 persist。
$persistMappings = @(
    @{ Label = 'codex-home'; Source = 'UserProfile/.codex'; Target = '$persist_dir/.codex'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/OpenAI/Codex'; Target = '$persist_dir/local'; EnsureTarget = $true }
)

$vendorShortcutExtraNames = @('ChatGPT')
$stopProcessNames = @('ChatGPT', 'Codex*')
