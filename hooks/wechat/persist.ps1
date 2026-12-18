$persistMappings = @(
    @{ Label = 'xwechat'; Source = 'AppData/Tencent/xwechat'; Target = '$persist_dir/xwechat'; EnsureTarget = $true }
)

$stopProcessNames = @('Weixin', 'WeChat', 'WeChatAppEx', 'WeChatOCR')
