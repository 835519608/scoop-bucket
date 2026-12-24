# 先断言管理员：避免 install hook 阶段先创建 persist 联接后才在 install.ps1 失败留下残留
Assert-AdminElevation -Reason 'ldplayer14（雷电模拟器 14）安装需要管理员 PowerShell（虚拟化驱动 / 系统服务）。' -InstallHint 'scoop install scoop-bucket/ldplayer14'
