$persistMappings = @(
    @{ Label = 'xwechat'; Source = 'AppData/Tencent/xwechat'; Target = '$persist_dir/xwechat'; EnsureTarget = $true }
)

$stopProcessNames = @('Weixin', 'WeChat', 'WeChatAppEx', 'WeChatOCR')

# 更新器在版本子目录下（如 4.2.2.8\WeixinUpdate.exe）
$updaterPatterns = @('*\WeixinUpdate.exe')
