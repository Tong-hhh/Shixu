import SwiftUI
import UserNotifications

let cal = Calendar.current
func day(_ d: Date, _ n: Int = 0) -> Date {
  cal.date(byAdding: .day, value: n, to: cal.startOfDay(for: d))!
}
func fmt(_ d: Date, _ pattern: String) -> String {
  let f = DateFormatter()
  f.locale = Locale(identifier: "zh_CN")
  f.dateFormat = pattern
  return f.string(from: d)
}
let colors = ["7C70D3", "328E9C", "DF8C47", "D66986", "5785D6", "5DA05A"]
extension Color {
  init(_ hex: String) {
    let v = Int(hex, radix: 16)!
    self.init(
      red: Double(v >> 16) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255)
  }
}
struct Project: Codable, Identifiable {
  var id = UUID()
  var name: String
  var hue: Int
  var sample = false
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
  func beginning(_ date: Date) -> Date {
    cal.date(bySettingHour: rawValue, minute: 0, second: 0, of: date)!
  }
}
struct Job: Codable, Identifiable {
  var id = UUID()
  var name: String
  var project: UUID?
  var start: Date
  var minutes = 30
  var lead = -1
  var done = false
  var note = ""
  var sample = false
  var period: Period?
  var scheduled: Date { period?.beginning(start) ?? start }
  var end: Date {
    guard let period else { return start.addingTimeInterval(Double(minutes) * 60) }
    if period == .evening { return day(start, 1) }
    return Period(rawValue: period.rawValue + 6)!.beginning(start)
  }
  var alarm: Date { scheduled.addingTimeInterval(-Double(lead) * 60) }
}
struct Board: Codable {
  var projects: [Project] = [], jobs: [Job] = []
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
    for j in jobs.filter({ $0.period == nil && !$0.done && $0.id != skip }).sorted(by: {
      $0.start < $1.start
    }) {
      if t.addingTimeInterval(Double(length) * 60) <= j.start { break }
      if j.end > t {
        t = Date(timeIntervalSince1970: ceil(j.end.timeIntervalSince1970 / 900) * 900)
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
    let queue = jobs.filter { !$0.done && $0.lead >= 0 && $0.alarm > Date() }.sorted {
      $0.alarm < $1.alarm
    }
    guard !queue.isEmpty else { return }
    Task {
      do {
        let ok = try await center.requestAuthorization(options: [.alert, .sound])
        guard token == version else { return }
        guard ok else {
          report("请在系统设置 → 通知 → 时序中允许通知，然后重新打开应用。")
          return
        }
        for j in queue.prefix(60) {
          guard version == token else { return }
          let c = UNMutableNotificationContent()
          c.title = j.name
          if let period = j.period {
            c.body = fmt(j.start, "M月d日") + period.label + " · 预计 \(j.minutes) 分钟"
          } else {
            c.body = "计划于 " + fmt(j.start, "M月d日 HH:mm") + " 开始 · \(j.minutes) 分钟"
          }
          c.sound = .default
          let trigger = UNCalendarNotificationTrigger(
            dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: j.alarm),
            repeats: false)
          try await center.add(
            UNNotificationRequest(identifier: j.id.uuidString, content: c, trigger: trigger))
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
  #if SCREENSHOTS
    init() {
      data = .example()
      locked = true
    }
  #else
    init() {
      if FileManager.default.fileExists(atPath: file.path) {
        do { data = try JSONDecoder().decode(Board.self, from: Data(contentsOf: file)) } catch {
          locked = true
          self.error = "数据读取失败，已停止写入。" + error.localizedDescription
        }
      } else {
        save(.example())
      }
    }
  #endif
  func refresh() { Alerts.shared.sync(data.jobs) { self.error = $0 } }
  func save(_ b: Board) {
    guard !locked else {
      error = "无法写入，请先检查 " + file.path
      return
    }
    do {
      try FileManager.default.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(b).write(to: file, options: .atomic)
      data = b
      refresh()
    } catch { self.error = error.localizedDescription }
  }
  func put(_ j: Job) {
    var b = data
    if let i = b.jobs.firstIndex(where: { $0.id == j.id }) {
      b.jobs[i] = j
    } else {
      b.jobs.append(j)
    }
    save(b)
  }
}
