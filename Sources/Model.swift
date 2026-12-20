import SwiftUI
import UserNotifications

let cal = Calendar.autoupdatingCurrent
func day(_ d: Date, _ n: Int = 0) -> Date {
  cal.date(byAdding: .day, value: n, to: cal.startOfDay(for: d))!
}
// Include adjacent days so the grid always runs from Monday to Sunday.
func monthDays(containing date: Date) -> [Date] {
  let month = cal.dateInterval(of: .month, for: date)!
  let offset = (cal.component(.weekday, from: month.start) + 5) % 7
  let count = cal.range(of: .day, in: .month, for: date)!.count
  let weeks = (offset + count + 6) / 7
  return (0..<(weeks * 7)).map { day(month.start, $0 - offset) }
}

func nextSevenDays(after date: Date) -> Range<Date> {
  day(date, 1)..<day(date, 8)
}
func fmt(_ d: Date, _ pattern: String) -> String {
  let f = DateFormatter()
  f.locale = Locale(identifier: "zh_CN")
  f.dateFormat = pattern
  return f.string(from: d)
}
func durationText(_ minutes: Int) -> String {
  let hours = minutes / 60
  let remainder = minutes % 60
  if hours == 0 { return "\(remainder) 分钟" }
  if remainder == 0 { return "\(hours) 小时" }
  return "\(hours) 小时 \(remainder) 分钟"
}

let colors = ["7C70D3", "328E9C", "DF8C47", "D66986", "5785D6", "5DA05A"]
extension Color {
  init(_ hex: String) {
    let v = Int(hex, radix: 16)!
    self.init(
      red: Double(v >> 16) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255)
  }
}
struct YearMonth: Codable, Equatable {
  var year: Int
  var month: Int

  static var current: YearMonth {
    let now = Date()
    let calendar = Calendar(identifier: .gregorian)
    return YearMonth(
      year: calendar.component(.year, from: now),
      month: calendar.component(.month, from: now))
  }
  var label: String { "\(year)年\(month)月" }
}

struct LongTermPlan: Codable {
  var month: YearMonth?
}

struct Project: Codable, Identifiable {
  var id = UUID()
  var name: String
  var hue: Int
  var sample = false
  var longTerm: LongTermPlan?
  var color: Color { Color(colors[hue]) }
}
enum Period: Int, Codable, CaseIterable {
  case dawn = 0
  case morning = 6
  case afternoon = 12
  case evening = 18
  var label: String { ["凌晨", "上午", "下午", "晚上"][rawValue / 6] }
  static func at(_ date: Date) -> Period {
    Period(rawValue: cal.component(.hour, from: date) / 6 * 6)!
  }
  static func starts(for dates: [Date]) -> [Date] {
    Set(dates.map { at($0).beginning($0) }).sorted()
  }
  func nextStart(after date: Date) -> Date {
    if self == .evening { return day(date, 1) }
    return Period(rawValue: rawValue + 6)!.beginning(date)
  }
  func beginning(_ date: Date) -> Date {
    cal.date(bySettingHour: rawValue, minute: 0, second: 0, of: date)!
  }
}
struct TaskTimeRules {
  let now: Date

  var firstMinute: Date {
    Date(timeIntervalSince1970: (floor(now.timeIntervalSince1970 / 60) + 1) * 60)
  }
  var suggestedTime: Date {
    let rounded = Date(timeIntervalSince1970: ceil(firstMinute.timeIntervalSince1970 / 900) * 900)
    return min(rounded, day(firstMinute, 1).addingTimeInterval(-60))
  }
  func allows(_ date: Date, asPeriod: Bool) -> Bool {
    asPeriod ? Period.at(date).nextStart(after: date) > now : date >= firstMinute
  }
  func allowsDay(_ date: Date, includeTime: Bool) -> Bool {
    day(date) >= day(includeTime ? firstMinute : now)
  }
  func allowsHour(_ hour: Int, on date: Date) -> Bool {
    if day(date) != day(firstMinute) { return day(date) > day(firstMinute) }
    return hour >= cal.component(.hour, from: firstMinute)
  }
  func allowsMinute(_ minute: Int, hour: Int, on date: Date) -> Bool {
    guard allowsHour(hour, on: date) else { return false }
    return day(date) != day(firstMinute) || hour != cal.component(.hour, from: firstMinute)
      || minute >= cal.component(.minute, from: firstMinute)
  }
}

struct Job: Codable, Identifiable {
  var id = UUID()
  var name: String
  var project: UUID?
  var start: Date?
  var minutes = 30
  var durationHours: Int {
    get { minutes / 60 }
    set { minutes = min(720, max(5, newValue * 60 + minutes % 60)) }
  }
  var durationMinutes: Int {
    get { minutes % 60 }
    set { minutes = min(720, max(5, durationHours * 60 + newValue)) }
  }
  var lead = -1
  var done = false
  var note = ""
  var sample = false
  var period: Period?
  var extraStarts: [Date]?
  // Periods follow the local calendar. Exact appointments remain absolute instants.
  var periodTimeZoneID: String?

  var times: [Date] {
    guard let start else { return [] }
    let dates = [start] + (extraStarts ?? [])
    guard let period else { return dates }
    var source = Calendar(identifier: .gregorian)
    source.timeZone = periodTimeZoneID.flatMap(TimeZone.init(identifier:)) ?? cal.timeZone
    if source.timeZone == cal.timeZone {
      return [period.beginning(start)] + (extraStarts ?? [])
    }
    var local = Calendar(identifier: .gregorian)
    local.timeZone = cal.timeZone
    return dates.enumerated().map { index, instant in
      let parts = source.dateComponents([.year, .month, .day, .hour], from: instant)
      let slot = index == 0 ? period : Period(rawValue: (parts.hour ?? 0) / 6 * 6) ?? period
      let date =
        local.date(
          from: DateComponents(
            year: parts.year, month: parts.month,
            day: parts.day, hour: 12)) ?? instant
      return slot.beginning(date)
    }
  }
  mutating func rememberLegacyPeriodZone() {
    guard let period, let start, periodTimeZoneID == nil else { return }
    // Older files store only the first period label. Prefer the current zone if it fits.
    if period.beginning(start) == start || extraStarts == nil {
      periodTimeZoneID = cal.timeZone.identifier
      return
    }
    // For legacy multi-period jobs the first start was normalized to a six-hour boundary.
    let utc = Int(start.timeIntervalSince1970)
    var offset = period.rawValue * 3600 - ((utc % 86400 + 86400) % 86400)
    if offset < -12 * 3600 { offset += 86400 }
    if offset > 14 * 3600 { offset -= 86400 }
    periodTimeZoneID = TimeZone(secondsFromGMT: offset)?.identifier
  }
  mutating func schedulePeriods(_ dates: [Date]) {
    let starts = Period.starts(for: dates)
    schedule(starts)
    // Keep the first period for compatibility with single-period tasks.
    period = starts.first.map(Period.at)
    if period != nil { periodTimeZoneID = cal.timeZone.identifier }
  }
  mutating func schedule(_ dates: [Date]) {
    let ordered = Set(
      dates.map { Date(timeIntervalSince1970: floor($0.timeIntervalSince1970 / 60) * 60) }
    ).sorted()
    period = nil
    periodTimeZoneID = nil
    start = ordered.first
    extraStarts = ordered.count > 1 ? Array(ordered.dropFirst()) : nil
    if start == nil { lead = -1 }
  }
  var entries: [Entry] {
    if start == nil { return [Entry(job: self, start: nil)] }
    return times.map { Entry(job: self, start: $0) }
  }
  func hasNewPastTimes(comparedTo original: Job?, now: Date) -> Bool {
    let rules = TaskTimeRules(now: now)
    let flexible = period != nil
    let retained = (original?.period != nil) == flexible ? Set(original?.times ?? []) : []
    return times.contains { !retained.contains($0) && !rules.allows($0, asPeriod: flexible) }
  }
  func occurs(on date: Date) -> Bool {
    times.contains { cal.isDate($0, inSameDayAs: date) }
  }
}

struct Entry: Identifiable {
  let job: Job
  let start: Date?
  var id: String {
    job.id.uuidString + "-" + (start.map { String($0.timeIntervalSince1970) } ?? "none")
  }
  var period: Period? { job.period == nil ? nil : start.map(Period.at) }
  var end: Date? {
    guard let start else { return nil }
    return period?.nextStart(after: start) ?? start.addingTimeInterval(Double(job.minutes) * 60)
  }
  var alarm: Date? {
    job.done || job.lead < 0 ? nil : start?.addingTimeInterval(-Double(job.lead) * 60)
  }
  func moved(to date: Date) -> Job? {
    guard let start else { return nil }
    var result = job
    let target = period?.beginning(date) ?? date
    let original = job.times
    let dates = original.map { $0 == start ? target : $0 }
    if period != nil {
      result.schedulePeriods(dates)
    } else {
      result.schedule(dates)
    }
    // Normalization can merge two times in the same minute or period.
    guard result.times.count == original.count else { return nil }
    return result
  }
  var sortDate: Date { start ?? .distantPast }
  var fixedInterval: DateInterval? {
    guard job.period == nil, let start, let end else { return nil }
    return DateInterval(start: start, end: end)
  }

}
struct Board: Codable {
  var projects: [Project] = [], jobs: [Job] = []
  var history: [Activity]?
  func unfinishedCount(in range: Range<Date>? = nil) -> Int {
    jobs.lazy.filter { job in
      guard !job.done else { return false }
      guard let range else { return true }
      return job.times.contains(where: range.contains)
    }.count
  }
  var taskProjects: [Project] { projects.filter { $0.longTerm == nil } }
  var longTermProjects: [Project] { projects.filter { $0.longTerm != nil } }

  static func example() -> Board {
    let p = ["官网改版", "客户跟进", "个人学习"].enumerated().map {
      Project(name: $0.element, hue: $0.offset, sample: true)
    }
    var b = Board(projects: p)
    func add(
      _ n: String, _ i: Int, _ h: Int, _ m: Int, _ len: Int, _ done: Bool = false, _ offset: Int = 0
    ) {
      b.jobs.append(
        Job(
          name: n, project: p[i].id,
          start: day(Date(), offset).addingTimeInterval(Double(h * 60 + m) * 60), minutes: len,
          done: done, sample: true))
    }
    add("整理首页设计反馈", 0, 9, 0, 30, true)
    add("确认客户需求清单", 1, 10, 0, 45, true)
    add("调整产品页布局", 0, 14, 0, 90)
    add("准备新版报价方案", 1, 16, 30, 60)
    add("阅读 SwiftUI 文档", 2, 20, 0, 30)
    add("梳理上线检查清单", 0, 10, 0, 45, false, 1)
    return b
  }
  func slot(from date: Date, length: Int, skip: UUID?) -> Date? {
    let base = day(date)
    let lower = max(base.addingTimeInterval(9 * 3600), date)
    var t = Date(timeIntervalSince1970: ceil(lower.timeIntervalSince1970 / 900) * 900)
    let occupied = jobs.filter { !$0.done && $0.id != skip }.flatMap(\.entries).compactMap(
      \.fixedInterval
    ).sorted()
    for interval in occupied {
      if t.addingTimeInterval(Double(length) * 60) <= interval.start { break }
      if interval.end > t {
        t = Date(timeIntervalSince1970: ceil(interval.end.timeIntervalSince1970 / 900) * 900)
      }
    }
    return t.addingTimeInterval(Double(length) * 60) <= base.addingTimeInterval(21 * 3600) ? t : nil
  }
}
class Alerts: NSObject, UNUserNotificationCenterDelegate {
  static let shared = Alerts()
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) { completionHandler([.banner, .sound]) }
  var version = 0
  @MainActor func sync(_ jobs: [Job], _ report: @escaping (String) -> Void) {
    version += 1
    let token = version
    let center = UNUserNotificationCenter.current()
    center.delegate = self
    center.removeAllPendingNotificationRequests()
    center.removeAllDeliveredNotifications()
    let queue = jobs.flatMap(\.entries).compactMap { entry -> (Entry, Date, Date)? in
      guard let start = entry.start, let alarm = entry.alarm, alarm > Date() else {
        return nil
      }
      return (entry, start, alarm)
    }.sorted { $0.2 < $1.2 }
    guard !queue.isEmpty else { return }
    Task {
      do {
        let ok = try await center.requestAuthorization(options: [.alert, .sound])
        guard token == version else { return }
        guard ok else {
          report("请在系统设置 → 通知 → 时序中允许通知，然后重新打开应用。")
          return
        }
        for (entry, start, alarm) in queue.prefix(60) {
          let j = entry.job
          guard version == token else { return }
          let c = UNMutableNotificationContent()
          c.title = j.name
          if let period = entry.period {
            c.body = fmt(start, "M月d日") + period.label + " · 预计 \(durationText(j.minutes))"
          } else {
            c.body = "计划于 " + fmt(start, "M月d日 HH:mm") + " 开始 · \(durationText(j.minutes))"
          }
          c.sound = .default
          let trigger = UNCalendarNotificationTrigger(
            dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: alarm),
            repeats: false)
          try await center.add(
            UNNotificationRequest(identifier: entry.id, content: c, trigger: trigger))
        }
      } catch { report(error.localizedDescription) }
    }
  }
}
@MainActor class Store: ObservableObject {
  @Published var data = Board()
  @Published var error = ""
  let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("Shixu/tasks.json")
  var locked = false
  var archive: SnapshotArchive {
    SnapshotArchive(directory: file.deletingLastPathComponent().appendingPathComponent("Snapshots"))
  }
  private var backupTimer: Timer?
  private var pendingBackup = true
  @Published var snapshots: [Snapshot] = []
  @Published var backupError = ""
  @Published var frequency = BackupFrequency(rawValue:
    UserDefaults.standard.object(forKey: "backupFrequency") as? Int ?? 3600) ?? .hourly {
    didSet {
      UserDefaults.standard.set(frequency.rawValue, forKey: "backupFrequency")
      backupError = ""
      pendingBackup = true
      checkBackup()
    }
  }

  func reloadSnapshots() {
    do { snapshots = try archive.list() }
    catch { backupError = error.localizedDescription }
  }

  func checkBackup() {
    guard !locked, frequency != .off, pendingBackup else { return }
    if let last = snapshots.first(where: { $0.kind == .auto }) {
      let elapsed = -last.date.timeIntervalSinceNow
      if elapsed >= 0 && elapsed < Double(frequency.rawValue) { return }
    }
    do {
      pendingBackup = try !archive.automatic(data, frequency: frequency)
      backupError = ""
      reloadSnapshots()
    } catch { backupError = "自动备份失败，" + error.localizedDescription }
  }

  func restore(_ snapshot: Snapshot) -> Bool {
    guard !locked else { return false }
    defer { reloadSnapshots() }
    do {
      let restored = try archive.prepareRestore(snapshot, current: data)
      guard persist(restored) else {
        backupError = error
        error = ""
        return false
      }
      return true
    } catch { backupError = "恢复失败，" + error.localizedDescription }
    return false
  }
  #if SCREENSHOTS
    init() {
      data = .example()
      locked = true
    }
  #else
    init() {
      if FileManager.default.fileExists(atPath: file.path) {
        do {
          var loaded = try JSONDecoder().decode(Board.self, from: Data(contentsOf: file))
          for i in loaded.jobs.indices { loaded.jobs[i].rememberLegacyPeriodZone() }
          data = loaded
        } catch {
          locked = true
          self.error = "数据读取失败，已停止写入。" + error.localizedDescription
        }
      } else {
        persist(.example())
      }
      checkBackup()
      backupTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] timer in
        Task { @MainActor in
          guard let self else { timer.invalidate(); return }
          self.checkBackup()
        }
      }
    }
  #endif
  func refresh() { Alerts.shared.sync(data.jobs) { self.error = $0 } }
  func save(_ b: Board, action: String? = nil) {
    persist(b.recordingChanges(from: data, action: action))
  }

  func clearHistory() {
    var board = data
    board.history = nil
    persist(board)
  }

  @discardableResult
  private func persist(_ b: Board) -> Bool {
    guard !locked else {
      error = "无法写入，请先检查 " + file.path
      return false
    }
    do {
      try FileManager.default.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(b).write(to: file, options: .atomic)
      data = b
      refresh()
      pendingBackup = true
      checkBackup()
      return true
    } catch {
      self.error = error.localizedDescription
      return false
    }
  }
  func put(_ j: Job, action: String? = nil) {
    var b = data
    if let i = b.jobs.firstIndex(where: { $0.id == j.id }) {
      b.jobs[i] = j
    } else {
      b.jobs.append(j)
    }
    save(b, action: action)
  }
}
