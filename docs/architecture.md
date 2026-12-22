# 时序的代码结构与维护指南

Windows 和 macOS 使用同一个 Vue 入口 [main.ts](../src/main.ts) 和同一个 Rust 入口 [lib.rs](../src-tauri/src/lib.rs)。[App.vue](../src/App.vue) 负责组合页面、弹窗和桌面事件。原 SwiftUI 实现位于 `legacy/macos`，仅作为兼容性对照。

## 从需求定位代码

| 需求 | 首先查看 | 相关代码 |
| --- | --- | --- |
| 修改侧栏和导航 | [Sidebar.vue](../src/components/Sidebar.vue) | [planner.ts](../src/stores/planner.ts) 中的导航与页面切换 |
| 调整任务卡片或完成状态 | [TaskCard.vue](../src/components/TaskCard.vue) | [TaskMenu.vue](../src/components/TaskMenu.vue)、[TimelineView.vue](../src/views/TimelineView.vue) |
| 调整周视图或月历 | [WeekPicker.vue](../src/components/WeekPicker.vue)、[MonthView.vue](../src/views/MonthView.vue) | [dates.ts](../src/domain/dates.ts)、[tasks.ts](../src/stores/tasks.ts) |
| 修改任务输入和排期校验 | [TaskEditor.vue](../src/dialogs/TaskEditor.vue)、[DatePicker.vue](../src/components/DatePicker.vue) | [scheduler.ts](../src/domain/scheduler.ts) |
| 编辑项目和长期项目 | [ProjectEditor.vue](../src/dialogs/ProjectEditor.vue)、[ProjectView.vue](../src/views/ProjectView.vue) | [projects.ts](../src/stores/projects.ts)、[project.ts](../src/types/project.ts) |
| 修改日志内容或检索 | [history.ts](../src/domain/history.ts)、[HistoryView.vue](../src/views/HistoryView.vue) | [board.ts](../src/stores/board.ts) |
| 调整快照和恢复 | [BackupView.vue](../src/views/BackupView.vue)、[backup.ts](../src/services/backup.ts) | [Rust 快照模块](../src-tauri/src/backup/mod.rs) |
| 修改全局样式或列表字号 | [样式入口](../src/styles/index.css)、[主题与基础样式](../src/styles/theme.css) | [settings.ts](../src/stores/settings.ts) |
| 新增快捷键或调整跨天行为 | [useDesktop.ts](../src/composables/useDesktop.ts) | [planner.ts](../src/stores/planner.ts) |
| 修改原生通知 | [通知服务](../src/services/notification.ts)、[Rust 通知入口](../src-tauri/src/notification/mod.rs) | [Windows](../src-tauri/src/platform/windows/mod.rs)、[macOS](../src-tauri/src/platform/macos/mod.rs) |

每日计划、未来七天、未排期、全部任务列表和普通项目共用时间线。它们的区别主要在 [tasks.ts](../src/stores/tasks.ts) 的筛选、分组和统计。新增相似列表时可复用这些视图。长期项目没有任务时间线，单独显示。字号和月历偏好保存在浏览器本地存储，备份频率随原生数据目录保存。

## 一次保存经过哪些模块

1. 编辑器修改独立草稿，取消时丢弃草稿。两个编辑器共用 [EditorShell.vue](../src/dialogs/EditorShell.vue)。
2. [planner.ts](../src/stores/planner.ts) 根据编辑结果创建新的任务或项目集合。[board.ts](../src/stores/board.ts) 生成操作日志，等待保存成功后再替换当前数据。项目和任务共用同一份 Board，避免界面里出现互相冲突的副本。
3. [storage.ts](../src/services/storage.ts) 声明每个操作的输入和输出。桌面模式使用 Tauri IPC，浏览器模式走 [preview.ts](../src/services/preview.ts) 的隔离数据。浏览器预览只用于界面开发，原子写入、快照保留策略和系统提醒要通过原生测试验证。
4. [commands](../src-tauri/src/commands/mod.rs) 获取互斥锁。[storage](../src-tauri/src/storage/mod.rs) 调用 [models](../src-tauri/src/models/mod.rs) 校验数据，检查外部写入并原子替换文件。Rust 保留原始 JSON 中的扩展字段。
5. 保存成功后，前端检查自动备份并按顺序更新系统提醒。排期、空档和提醒时间统一由共享 TypeScript 模块计算，平台代码只负责向系统提交提醒。

## 修改数据格式时

- 先检查 [任务和数据文件类型](../src/types/task.ts) 及 [项目类型](../src/types/project.ts)。为旧文件没有的字段提供兼容处理。新增持久化字段时同步检查 Rust 校验、快照恢复、编辑器和历史记录。
- 界面时间用 Unix 毫秒，JSON 时间用自 2001-01-01 UTC 起的秒数。用 `stamp` 和 `instant` 转换。定时任务保存绝对时刻，时段任务按原始时区还原当地日历日期。
- 同一任务可能有多个时间线条目。完成进度按任务去重，剩余工作量按未完成的安排累加。快照只保存项目和任务，恢复保留当前历史并先保存安全快照。
- 在 [共享样本](../tests/fixtures/board.json) 中只放示例数据。JavaScript、Rust 和历史 Swift 模型均读取它。涉及排期规则的改动请在香港和洛杉矶两个时区运行单元测试。

## 验证与发布

从仓库根目录执行，环境准备见 [开发指南](../README_zh.md#开发和双端维护)。

```sh
npm ci
npm run typecheck
npm test
npm run build
npm run test:ui
cargo test --locked --release --features custom-protocol --manifest-path src-tauri/Cargo.toml
```

- [单元测试](../tests/unit/model.test.js) 检查时区、排期、日志与提醒计算。
- [界面测试](../tests/e2e/ui.mjs) 使用固定时间、固定视口和隔离数据，输出截图到 `build/screenshots/`。跨系统的字体渲染可能不同，比较截图时使用相同系统和浏览器。
- [Rust 集成测试](../tests/integration/storage.rs) 通过公开的存储操作验证文件锁、异常保护、快照保留和恢复。Cargo 通过 [Cargo.toml](../src-tauri/Cargo.toml) 中的 `[[test]]` 找到仓库根目录的测试。
- [工作流](../.github/workflows/build.yml) 还会分别执行 Windows 和 Mac 的打包脚本。打包后的 `--smoke-test` 使用临时目录并跳过真实通知，通知权限和实际送达需要在对应系统确认。
