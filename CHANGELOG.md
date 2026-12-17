# Changelog

## 1.0.0 — Unreleased

First public release candidate for Apple Silicon Macs running macOS 14 or later.

- Organize tasks by project and review them in daily, next-seven-day and all-task views.
- Choose an exact start time or a flexible six-hour period. The calendar shows weekdays.
- Find an open slot, check overlaps, postpone tasks and schedule local reminders.
- Store projects and tasks in a local JSON file. The first launch includes removable examples.

### Upgrading from the private prototype

The public build uses `org.shixuapp.Shixu`. Quit the prototype and back up
`~/Library/Application Support/Shixu/tasks.json` before switching. Both builds
use the same file. Running both can overwrite changes. Review notification
permissions for the new app and disable any duplicate reminders from the old one.
