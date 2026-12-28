# scoop-bucket

个人 [Scoop](https://scoop.sh) bucket。版本与 hash 由 GitHub Actions **Excavator** 每 4 小时自动更新，并由 **Checkver Health** 每 4 小时全量巡检（检测失败 + 长期落后告警）。所有应用更新统一由 Scoop 控制，内置更新器在安装/升级时自动隔离。

## 版本检测约定

优先使用官方结构化接口（GitHub API `checkver: "github"`、JSON `jsonpath`、或官方更新 API 的 `checkver.script` 输出 `version=====url` + `autoupdate.url: "$matchUrl"`），hash 统一 `{"mode": "download"}` 由 Scoop 下载后计算；避免依赖安装包文件名或 HTML 文案正则（厂商改名/改版会导致静默漏更）。新增/修改 manifest 后可本地执行 `checkver.ps1 -Dir bucket` 验证。

## 使用

```powershell
scoop bucket add scoop-bucket https://github.com/835519608/scoop-bucket
scoop install scoop-bucket/<app>
scoop update *
```

## 应用

| 应用 | 说明 |
|------|------|
| altrun | 轻量启动器 |
| winmemorycleaner | RAM 清理（需管理员） |
| argus | Windows 任务管理器 |
| arke | Windows 文件管理器 |
| winc | 轻量桌面编辑器 |
| pixpin | 截图 / 贴图 / OCR |
| mpv | 跨平台媒体播放器 |
| flclash | FlClash 代理客户端 |
| dbx | 数据库管理 |
| moor | 本地 MCP 网关 |
| symm | 软链接管理（CLI + GUI） |
| CLIProxyAPI | 多 CLI → 兼容 API |
| cccc | 多编码代理协作中心（CLI + Web UI，常驻 daemon） |
| hbuilderx | HBuilderX（uni-app / 多端 IDE） |
| motty | SSH 工作台 |
| winshun | 文件 / 内容搜索 |
| g-helper | 华硕笔记本轻量控制 |
| deskflow | 键鼠共享（MSI 服务，锁屏可用） |
| grokbuild | Grok Build 桌面端（原 Cursor） |
| codebuddy-cn | CodeBuddy IDE 国内版 |
| workbuddy-cn | WorkBuddy 国内版 |
| deepseek-harness | DeepSeek Harness 桌面端 |
| chatgpt | OpenAI ChatGPT 桌面端（MSIX） |
| dingtalk | 钉钉 |
| wechat | 微信 4.x |
| douyin | 抖音电脑版 |
| steam | Steam（需管理员） |
| uu | 网易 UU 加速器（需管理员） |
| uuyc | 网易 UU 远程（需管理员） |
| todesk | ToDesk 远程桌面 |
| ldplayer14 | 雷电模拟器 14（Android 模拟器，需管理员） |
| wegame | WeGame |
| metatrader4 | MT4 便携模板（多开 `bin/mt-clone.ps1`） |
| metatrader5 | MT5 便携模板（多开 `bin/mt-clone.ps1`） |

用户数据在 Scoop `persist`（AppData / LocalAppData / 用户目录经 Junction 联到 persist，避免占 C 盘系统盘空间——前提是 Scoop 根目录不在 C:）。

快捷方式：Scoop 本身只在开始菜单 **Scoop Apps** 下创建入口。安装/升级后 hook 会再清三层残留：① 桌面/开始菜单根目录里指向本 app 的厂商 `.lnk`（如 Inno 写的 `Programs\Cursor.lnk`）；② 名称命中 `$vendorShortcutExtraNames` / 快捷方式叶名的副本；③ Scoop Apps 内「指向本 app、但不在当前 `manifest.shortcuts`」的旧入口（Scoop 升级改名时不会删旧 `.lnk`，例如曾用的 `7-Zip.lnk` vs 现在的 `7-Zip\7-Zip File Manager.lnk`）。

开机自启跟应用内开关：安装器可不默认打开；更新只把 Run / 计划任务 / 服务指回 `current`；卸载才清理。若计划任务报 740，检查 exe 是否勾了「以管理员身份运行此程序」。

公共能力统一收敛在 `bin/utils.ps1`（persist 联接、版本目录解析、进程/服务、注册表、快捷方式、portable 初始化、更新器隔离）；仓库不做旧版本迁移/兼容脚本，宿主机环境一次性清理到位。Scoop 原生 `persist` 升级时生成的 `<name>.original` 冗余备份由 `bin/hook.ps1` 在 post_install 统一清理，避免 `scoop cleanup` 删除旧版本目录时报 Access denied，且不依赖对 Scoop 本体的本地补丁。

`bin/hook.ps1` 会按 phase 自动：加载 `hooks/<app>/persist.ps1`（`$persistMappings` / `$vendorShortcutExtraNames` / `$stopProcessNames` / `$updaterPatterns` / `$updaterDenyExecPatterns`）→ 安装联接或卸载停进程并拆联接 → 执行可选的专属脚本 → 禁用内置更新器（`$updaterPatterns` 按原相对路径移到 `persist\_disabled_updaters\<app>\`；`$updaterDenyExecPatterns` 保留文件仅追加 Everyone 拒绝执行 ACL，适用于把更新器当启动必需文件的应用如 uu；二者均可回滚，仅匹配显式列出的独立更新器文件）→ 清厂商图标。无额外逻辑时 manifest 可挂 `hooks/_shared/post_install.ps1`（或 `pre_uninstall` / `uninstall`）。

## 仓库

```
bucket/                 manifest
bin/                    hook.ps1 · utils.ps1 · mt-clone.ps1
hooks/<app>/            persist.ps1 + 仅保留有额外逻辑的 phase 脚本
hooks/_shared/          无专属逻辑时的 phase 入口
.github/workflows/      Excavator · Checkver Health · Issues
```

Hash 校验失败可开 issue，标题：`app@version: Hash check failed`。
