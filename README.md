# scoop-bucket

个人 [Scoop](https://scoop.sh) bucket。版本与 hash 由 GitHub Actions **Excavator** 每 4 小时自动更新。

## 使用

```powershell
scoop bucket add scoop-bucket https://github.com/835519608/scoop-bucket
scoop install scoop-bucket/<app>
scoop update *
```

## 应用

| 应用 | 说明 |
|------|------|
| altrun | AltRun 启动器 |
| winmemorycleaner | RAM 清理（替代 Mem Reduct） |
| argus | 现代 Windows 任务管理器 |
| arke | 不卡顿的 Windows 文件管理器 |
| winc | 轻量桌面编辑器（Rust + CPUI） |
| pixpin | 截图 / 贴图 / OCR |
| dbx | 数据库管理 |
| moor | 本地 MCP 网关 |
| symm | 软链接管理（CLI + GUI） |
| CLIProxyAPI | 多 CLI → 兼容 API |
| hbuilderx | DCloud HBuilderX |
| motty | SSH 工作台 |
| winshun | Win顺文件搜索 |
| g-helper | ASUS 轻量控制（替代 Armoury Crate） |
| cursor | Cursor 最新版 |
| cursor327 | Cursor 钉死 3.27.12（与最新版可并存，shim=`cursor327`） |
| codebuddy-cn | CodeBuddy IDE 国内版 |
| workbuddy-cn | WorkBuddy 国内版 |
| deepseek-harness | DeepSeek Harness |
| dingtalk | 钉钉 |
| wechat | 微信 4.x / Weixin |
| douyin | 抖音电脑版 |
| steam | Steam（nightly；需管理员） |
| uu | 网易 UU 加速器（需管理员） |
| uuyc | 网易 UU 远程（需管理员） |
| todesk | ToDesk（nightly；服务清理需管理员） |
| wegame | WeGame（客户端会自更新，Scoop 版本可能落后） |
| metatrader4 | MT4 便携模板（半手动；多开 `bin/mt-clone.ps1`） |
| metatrader5 | MT5 便携模板（半手动；多开 `bin/mt-clone.ps1`） |

用户数据在 Scoop `persist`（AppData / LocalAppData / 用户目录经 Junction 联到 persist，避免占 C 盘系统盘空间——前提是 Scoop 根目录不在 C:）。

快捷方式：只保留开始菜单 **Scoop Apps** 入口；安装/升级后会清掉厂商桌面图标与其它开始菜单重复项。

`bin/hook.ps1` 会按 phase 自动：加载 `hooks/<app>/persist.ps1`（`$persistMappings` / `$vendorShortcutExtraNames` / `$stopProcessNames`）→ 安装联接或卸载停进程并拆联接 → 执行可选的专属脚本 → 清厂商图标。无额外逻辑时 manifest 可挂 `hooks/_shared/post_install.ps1`（或 `pre_uninstall` / `uninstall`）。

## 仓库

```
bucket/                 manifest
bin/                    hook.ps1 · utils.ps1 · mt-clone.ps1
hooks/<app>/            persist.ps1 + 仅保留有额外逻辑的 phase 脚本
hooks/_shared/          无专属逻辑时的 phase 入口
.github/workflows/      Excavator · Issues
```

Hash 校验失败可开 issue，标题：`app@version: Hash check failed`。
