# ChatGPT 桌面端（OpenAI.Codex MSIX）：
# %USERPROFILE%\.codex 对话/凭据；%LOCALAPPDATA%\OpenAI\Codex 运行时；
# %APPDATA%\Codex 与 %LOCALAPPDATA%\Codex 是 WebView / 日志，同样联走，避免留在 C:。
$persistMappings = @(
    @{ Label = 'codex-home'; Source = 'UserProfile/.codex'; Target = '$persist_dir/.codex'; EnsureTarget = $true }
    @{ Label = 'local'; Source = 'LocalAppData/OpenAI/Codex'; Target = '$persist_dir/local'; EnsureTarget = $true }
    @{ Label = 'roaming-codex'; Source = 'AppData/Codex'; Target = '$persist_dir/roaming-codex'; EnsureTarget = $true }
    @{ Label = 'local-codex'; Source = 'LocalAppData/Codex'; Target = '$persist_dir/local-codex'; EnsureTarget = $true }
)

$vendorShortcutExtraNames = @('ChatGPT')
$stopProcessNames = @('ChatGPT', 'Codex*')
