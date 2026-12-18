# 停进程由 persist.ps1 $stopProcessNames + hook.ps1 处理；此处只清微信特有注册

Remove-Item -Path (Join-Path $env:APPDATA 'Tencent\xwechat\config\51a1fffea11325a1e4104c6b3de47af7.ini') -Force -ErrorAction SilentlyContinue
Remove-ItemProperty -Path 'HKCU:\Software\Tencent\Weixin' -Name 'FileSavePath' -Force -ErrorAction SilentlyContinue
Remove-ItemProperty -Path 'HKCU:\Software\Tencent\Weixin' -Name 'InstallPath' -Force -ErrorAction SilentlyContinue
