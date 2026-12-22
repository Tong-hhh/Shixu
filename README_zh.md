# 时序 · Shixu

[English](README.md) · [更新记录](CHANGELOG.md) · [MIT 许可证](LICENSE)

时序是本地任务管理工具。Windows 和 macOS 使用同一套 Tauri 2、Rust 和 Vue 3 代码，沿用原版的周视图、每日时间线和数据格式。

![时序每日计划](docs/screenshots/desktop.png)

## 安装和升级

从 [Releases](https://github.com/Tong-hhh/Shixu/releases) 选择带有对应平台附件的版本。

- **Windows x64** 下载 `Shixu-版本-windows-x64-setup.exe`。运行安装程序，安装后从开始菜单打开「时序」。需要 WebView2 运行时。
- **Apple Silicon、macOS 14 及以上** 下载 `Shixu-版本-macos-arm64.zip`。解压后将「时序.app」拖入「应用程序」。当前构建采用本地临时签名，未经过 Apple 公证。只打开来源可信且已校验的文件，请保留系统安全防护。

升级前退出所有旧版并自行备份数据目录。首次读取已有任务时，新版会在同目录创建 `tasks.json.before-tauri`，已有同名备份不会覆盖。请勿同时使用新旧版写入同一文件。字体、显示方式、备份间隔等偏好可能需重新设置。

## 日常使用

1. 点击「我的项目」旁的 ＋ 新建项目。选中项目，按 **⌘N**（Mac）或 **Ctrl+N**（Windows）添加任务。点击铅笔或右键项目名称可编辑。删除项目会保留其中的任务。
2. 选「不设时间」将任务留在「未排期」。选「具体时间」可用日期、小时和分钟选择器安排会议。选「只选时段」可将任务留给凌晨、上午、下午或晚上。
3. 多个时间或时段可以分布在同一天或不同日期。每次安排都计入预计工作量，每项任务只计算一次进度。确认完成任意一次后，整项任务完成并取消后续提醒。
4. 「查找当天空档」在 09:00 至 21:00 内按 15 分钟间隔查找空闲时间，避开未完成的定时安排。时段任务不占具体空档。保存编辑后生效。
5. 在每日计划切换周和日期，单击任务编辑，点击「…」延后 15 分钟或移到明天。未来七天从明天开始。全部任务可切换列表和月历。用 **⌘F / Ctrl+F** 搜索名称或备注。
6. 长期项目可以只保存名称，也可以指定年月。长期项目不占每日计划。

[查看日期与时间选择器](docs/screenshots/picker.png) · [查看月历](docs/screenshots/month.png)

## 数据、提醒与恢复

| 平台 | 数据目录 |
| --- | --- |
| Windows | `%LOCALAPPDATA%\Shixu\` |
| macOS | `~/Library/Application Support/Shixu/` |

- 项目、任务、备注和最近 500 条操作记录保存在明文 `tasks.json`。操作记录支持搜索，备注仅记录是否变动。清空日志不会删除任务。
- 两端使用相同文件格式，无云同步。换机时先退出两端应用，分别备份数据目录，再复制 `tasks.json`。如需迁移快照，另复制 `Snapshots/`。复制会替换目标文件，不会合并两份日程。
- 可关闭自动快照，或选择每次保存、每 5 分钟、每 15 分钟、每小时（默认）、每天。应用运行时只对变化的任务和项目创建自动快照，保留最近 100 份。手动快照和恢复前快照单独保留，可预览和删除。恢复时保留本机日志和频率设置。
- 请在系统中允许「时序」发送通知。应用启动、保存、恢复或检测到跨天和时区变化时，重新提交最近 60 条未来提醒。时段从本地 00:00、06:00、12:00、18:00 开始。具体时间保留绝对时刻，时段尽量保持原日历日期。实际送达取决于系统权限和通知设置。
- 如果任务文件损坏、被其他进程修改或已被新客户端锁定，写入会停止。先另存原文件，再退出全部客户端，检查数据或恢复已知有效的备份。

## 开发和双端维护

安装 Node.js 24、Rust stable。Windows 使用 MSVC 工具链及 Visual Studio C++ 构建工具、Windows SDK、WebView2。Mac 使用 Xcode 命令行工具。项目依赖通过两个锁文件固定。

```sh
npm ci
npm run tauri dev
```

桌面开发模式会访问本地数据。纯界面调试可运行 `npm run dev` 在浏览器中查看隔离的示例数据。浏览器预览使用 localStorage，不会读写桌面目录或提交系统提醒。

```sh
npm run typecheck
npm test
npm run build
cargo test --locked --release --features custom-protocol --manifest-path src-tauri/Cargo.toml
npm run test:ui
```

界面测试在 Windows 使用 Edge，在 Mac 先运行 `npx playwright install webkit`。测试截图保存在 `build/screenshots`。

- Windows 打包运行 `.\scripts\package-windows.ps1`。若使用 Windows GNU 工具链，加 `-Gnu` 以包含 WebView2Loader.dll。
- macOS 打包运行 `bash scripts/package-macos.sh`。两个脚本都在临时数据目录执行启动测试，并在 `build/` 中生成应用包及 SHA-256 校验文件。
- [代码结构与维护指南](docs/architecture.md) 按功能列出改动入口、数据流和验证方法。Vue 组件位于 `src/components/`，页面和弹窗分布在 `views/`、`dialogs/`，Pinia 管理状态，`src/domain/` 保存共享的 TypeScript 业务规则。Rust 存储、快照、通知和平台接口位于 `src-tauri/src/`。
- `legacy/macos/` 是原 SwiftUI 代码，只保留作行为对照和格式兼容性测试。日常改动只维护新客户端。数据格式变化时同步更新 `tests/fixtures/board.json` 与测试。Swift 日期为自 2001-01-01 UTC 起的秒数。
- 版本号保持 `package.json` 和 `src-tauri/Cargo.toml` 一致，并更新锁文件。GitHub Actions 在两端分别测试和打包。推送匹配版本号的标签后，发布任务会核对两个包及校验和，再创建同一个 Release。
