# Shixu · 时序

[简体中文](README_zh.md) · [Changelog](CHANGELOG.md) · [MIT](LICENSE)

Shixu is a local task planner for macOS. Create tasks inside projects and see them together in one daily timeline. When you know a task belongs in the afternoon but have no fixed start time, choose a time period and leave your calendar open.

**Apple Silicon · macOS 14+ · SwiftUI · Simplified Chinese interface**

![Daily view with three sample projects and five tasks](docs/screenshots/today.png)

## Plan a day

1. Click **＋** next to **我的项目** to add a project. Select it and press **⌘N**.
2. Choose **具体时间** for an appointment or **只选时段** for a flexible task. Add an estimate and optionally set a reminder.
3. Open **每日计划** to see all projects together. Click a task to edit it or use **…** to move it to tomorrow.

**查找当天空档** suggests the first available slot between 09:00 and 21:00, in 15-minute increments. Only unfinished fixed tasks reserve time. Review the suggestion before saving. Flexible tasks count toward the workload and use 00:00, 06:00, 12:00 or 18:00 as the start for reminders.

<details>
<summary>Calendar and time picker</summary>

![Calendar with weekday labels and separate hour and minute columns](docs/screenshots/calendar.png)

</details>

## Build and run

Install Apple's Command Line Tools with `xcode-select --install` if needed. From the repository root, run the following commands. No third-party packages are required.

```sh
./scripts/test.sh
./scripts/build.sh
open build/时序.app
```

The build produces an ad-hoc signed app, a ZIP and a SHA-256 checksum in `build/`. Downloaded binaries are not notarized and may be blocked by macOS. Building locally is recommended.

## Data and reminders

- Tasks and notes are stored as plain JSON in `~/Library/Application Support/Shixu/tasks.json`. Quit the app before copying or restoring this file. There is no cloud sync or automatic backup.
- On first launch, **清除示例数据** removes the example tasks and empty sample projects. The screenshots above use only examples.
- Allow notifications in System Settings to receive reminders. Shixu queues the next 60 reminders on launch, after saves and when the running app detects a new day.
- Moving from the prototype? See the [upgrade notes](CHANGELOG.md).

## Development

`Sources/` contains the SwiftUI views and model. App metadata and the icon generator live in `Resources/`. Test cases live in `Tests/`. Run `./scripts/screenshots.sh` in a macOS desktop session to regenerate both previews from an isolated sample store.

Before submitting a change, run the tests and build. Include the macOS version and steps to reproduce any reported issue. Use sample data in screenshots and keep personal task files private.
