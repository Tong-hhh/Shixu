# Changelog

## 1.1.0 — Unreleased

- Plan long-term projects, leave tasks unscheduled and add multiple dates or time slots to a task.
- Browse the monthly calendar and preserve local time slots when changing time zones.
- Search recent activity and preview or restore manual and automatic backups.
- Publish the verified app archive and SHA-256 checksum to GitHub Releases on version tags.

## 1.0.0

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
