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

Open **长期项目** and press **⌘N** to save a long-term project with just a name. Choose **指定月份** to add a year and month. Click a project to change or clear the month. These projects stay in a separate list outside the daily schedule.

Select **不设时间** to save a task without a date or time. Find it later under **未排期**. For multiple times on the same or different days, choose **具体时间** and click **添加时间**. Each time reserves the specified duration and can trigger a reminder. The task counts once toward progress. Checking it off at any time completes the entire task and cancels future reminders.

Under **只选时段**, click **添加时段** to add another time period. Choose a date and period for each row. Periods can be on the same day or different days. Each can trigger a reminder. Confirming completion once completes the whole task.

<details>
<summary>Calendar and time picker</summary>

![Calendar with weekday labels and separate hour and minute columns](docs/screenshots/calendar.png)

</details>

## Installation

Both options require an Apple Silicon Mac (M series) running macOS 14 or later.

### Option 1 — Download the app

1. Open **Releases** on this repository’s GitHub page and select the latest stable release.
2. Under **Assets**, download the ZIP named like `Shixu-1.0.0-arm64.zip`. **Source code (zip)** contains the source files for option 2. If no app ZIP is available, use option 2.
3. Double-click the ZIP in Finder and drag `时序.app` into **Applications**.
4. Open **Applications** and double-click **时序**. No developer tools are required.

### If macOS blocks the first launch

The app uses an ad hoc signature and has not been notarized by Apple. If macOS says it cannot verify the developer or check the app for malicious software, **only proceed if you trust the source and are confident the app has not been altered**.

1. Dismiss the alert after trying to open **时序**.
2. Go to **Apple menu  → System Settings → Privacy & Security**. Scroll down to **Security**.
3. Find the message for **时序** and click **Open Anyway**. Authenticate if prompted, then confirm **Open**.

If the button is missing, try opening the app once more and check again. On a managed Mac, contact your administrator. **Stop if macOS reports damage, malware or a risk of harm to your Mac.** Do not override those warnings or disable Gatekeeper. See [Apple’s guide to opening apps safely](https://support.apple.com/en-us/102445).

### Option 2 — Build from source

1. On the GitHub repository page, choose **Code → Download ZIP** and extract the archive, or clone the repository with Git.
2. If you need Apple’s Command Line Tools, run `xcode-select --install` in Terminal and finish the installation.
3. In Terminal, type `cd ` (including the space), drag the extracted project folder into the window and press Return. Check that the folder contains `Sources/` and `scripts/`.
4. Run these commands from that folder.

```sh
./scripts/test.sh
./scripts/build.sh
open build/时序.app
```

Run `build/时序.app` directly. The build script packages this app in the release ZIP, extracts it, compares all files and verifies the signature. Cleaning `build/` removes the app. Task data is stored separately.

## Data and reminders

- Tasks and notes are stored as plain JSON in `~/Library/Application Support/Shixu/tasks.json`. Quit the app before copying or restoring this file. There is no cloud sync.
- Open 备份快照 in the sidebar for manual snapshots or choose off, every save, every 5 or 15 minutes, hourly (default), or daily. The app checks at startup and while running. After the first snapshot, automatic backups skip unchanged schedules.
- The adjacent `Snapshots/` directory stores projects, tasks, notes and reminder settings as plain JSON. The latest 100 automatic snapshots are kept. Manual and pre-restore snapshots remain until deleted. Preview a schedule before restoring. The app backs up the current schedule before replacing it, retaining the live activity log and backup preference.
- Open 操作日志 at the bottom of the sidebar to search by task, project, action, or date (such as `12-19`). The task file keeps the latest 500 changes locally, including deleted task names and schedules. Note edits are logged without their contents. Clearing the log removes all entries and preserves tasks and projects.
- On first launch, **清除示例数据** removes the example tasks and empty sample projects. The screenshots above use only examples.
- Allow notifications in System Settings to receive reminders. Shixu queues the next 60 reminders on launch, after saves and when the running app detects a new day.
- Moving from the prototype? See the [upgrade notes](CHANGELOG.md).

## Development

`Sources/` contains the SwiftUI views and model. App metadata and the icon generator live in `Resources/`. Test cases live in `Tests/`. Run `./scripts/screenshots.sh` in a macOS desktop session to regenerate both previews from an isolated sample store.

Before submitting a change, run the tests and build. Include the macOS version and steps to reproduce any reported issue. Use sample data in screenshots and keep personal task files private.

To publish a release, push a tag matching `CFBundleShortVersionString` in `Resources/Info.plist` with a `v` prefix (for example, `v1.1.0`). GitHub Actions runs the tests, builds the app, verifies the signature and checksum, then creates a release with the ZIP and SHA-256 file. It will not overwrite an existing release.
