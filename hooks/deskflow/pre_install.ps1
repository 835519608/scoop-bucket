# pre_install 不在 hook 的 persist 阶段；先断言管理员，避免随后 install 联接 ProgramData 失败。
Assert-AdminElevation -Reason 'deskflow MSI 需管理员（系统服务 + ProgramData 联接）。' -InstallHint 'scoop install scoop-bucket/deskflow'
