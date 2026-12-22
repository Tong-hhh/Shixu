# Shixu · 时序

[简体中文使用与开发指南](README_zh.md) · [Changelog](CHANGELOG.md) · [MIT](LICENSE)

Shixu is a local task planner with a Simplified Chinese interface. Windows and macOS use one Tauri 2, Rust and Vue 3 application.

![Daily timeline with example tasks](docs/screenshots/desktop.png)

## Use Shixu

Choose the appropriate installer on [Releases](https://github.com/Tong-hhh/Shixu/releases) when available. Windows x64 uses an NSIS installer with WebView2. On Apple Silicon with macOS 14 or later, unzip the macOS archive and move 时序.app to Applications. The Mac builds use ad hoc signing and are not notarized.

Create projects with **＋** and tasks with **Ctrl+N** or **⌘N**. Search with **Ctrl+F** or **⌘F**. Assign exact appointments, flexible periods, or no time. View a week, a daily timeline or a month. Multiple appointments count toward workload individually. Completing one marks the whole task complete. Long-term projects can have an optional target month.

## Upgrade safely

Quit older versions and back up your data before upgrading. The app reads the existing Swift JSON format and saves a one-time copy of existing data as `tasks.json.before-tauri`. Tasks, notes and history are stored in plaintext. The app does not sync devices. To transfer your schedule, quit both apps, back up both folders, then copy `tasks.json` and optionally `Snapshots/` between them.

- macOS uses `~/Library/Application Support/Shixu/`.
- Windows uses `%LOCALAPPDATA%\Shixu\`.

Grant notification permission for reminders. Restoring a snapshot saves a safety copy and retains your local activity history and backup interval.

## Development

Use Node 24, stable Rust and the native build tools for your OS. Windows requires the Visual Studio C++ workload, Windows SDK and WebView2. macOS requires Xcode command line tools.

```sh
npm ci
npm run tauri dev
```

The desktop client uses real local data. For a browser preview with isolated sample data run `npm run dev`.

```sh
npm run typecheck
npm test
npm run build
cargo test --locked --release --features custom-protocol --manifest-path src-tauri/Cargo.toml
npm run test:ui
```

UI tests use Edge on Windows and Playwright WebKit on macOS. Run `npx playwright install webkit` first on macOS. Build the desktop artifacts with `.\scripts\package-windows.ps1` or `bash scripts/package-macos.sh`. The Windows GNU toolchain requires the script's `-Gnu` switch.

[Architecture guide (Chinese)](docs/architecture.md) · The Vue interface, Pinia stores and shared TypeScript scheduling logic live in `src/`. Rust persistence and native notification adapters live in `src-tauri/`. The original SwiftUI implementation in `legacy/macos/` serves as a compatibility reference. Both implementations use the fixture under `tests/fixtures/`. CI builds both platforms and checks both artifacts before publishing a matching version tag.
