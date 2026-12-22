import Foundation

enum BackupFrequency: Int, CaseIterable {
  case off = -1, onSave = 0, fiveMinutes = 300, quarterHour = 900, hourly = 3600, daily = 86400
  var label: String {
    switch self {
    case .off: return "关闭"
    case .onSave: return "每次保存"
    case .fiveMinutes: return "每 5 分钟"
    case .quarterHour: return "每 15 分钟"
    case .hourly: return "每小时"
    case .daily: return "每天"
    }
  }
}

struct Snapshot: Identifiable, Equatable {
  enum Kind: String {
    case auto, manual, safety
    var label: String {
      switch self {
      case .auto: return "自动"
      case .manual: return "手动"
      case .safety: return "恢复前"
      }
    }
  }
  let url: URL
  let date: Date
  let kind: Kind
  var id: String { url.lastPathComponent }
  static func == (lhs: Snapshot, rhs: Snapshot) -> Bool { lhs.id == rhs.id }
  var timestamp: String { fmt(date, "yyyy-MM-dd HH:mm:ss") }

  init?(url: URL) {
    let parts = url.deletingPathExtension().lastPathComponent.components(separatedBy: "_")
    guard url.pathExtension == "json", parts.count == 3,
      let micros = Int64(parts[0]), let kind = Kind(rawValue: parts[1]),
      UUID(uuidString: parts[2]) != nil else { return nil }
    self.url = url.absoluteURL
    self.date = Date(timeIntervalSince1970: Double(micros) / 1_000_000)
    self.kind = kind
  }

  func read() throws -> Board {
    var board = try JSONDecoder().decode(Board.self, from: Data(contentsOf: url))
    guard board.projects.allSatisfy({ colors.indices.contains($0.hue) }),
      Set(board.projects.map(\.id)).count == board.projects.count,
      Set(board.jobs.map(\.id)).count == board.jobs.count
    else { throw CocoaError(.fileReadCorruptFile) }
    for i in board.jobs.indices { board.jobs[i].rememberLegacyPeriodZone() }
    return board
  }
}

struct SnapshotArchive {
  static let limit = 100
  let directory: URL

  func list() throws -> [Snapshot] {
    guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
    return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
      .compactMap(Snapshot.init).sorted { $0.date > $1.date }
  }

  // Keep the live operation history separate, including when restoring an older schedule.
  private func encoded(_ board: Board) throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    return try encoder.encode(Board(projects: board.projects, jobs: board.jobs))
  }

  @discardableResult
  func write(_ board: Board, kind: Snapshot.Kind, at now: Date = Date()) throws -> Snapshot {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let stamp = Int64(now.timeIntervalSince1970 * 1_000_000)
    let url = directory.appendingPathComponent("\(stamp)_\(kind.rawValue)_\(UUID()).json")
    try encoded(board).write(to: url, options: .atomic)
    return Snapshot(url: url)!
  }

  // False means the interval has not elapsed and an unsaved change may still be pending.
  @discardableResult
  func automatic(_ board: Board, frequency: BackupFrequency, at now: Date = Date()) throws -> Bool {
    guard frequency != .off else { return false }
    let existing = try list().filter { $0.kind == .auto }
    if let latest = existing.first {
      let age = now.timeIntervalSince(latest.date)
      if age >= 0 && age < Double(frequency.rawValue) { return false }
      if try encoded(board) == (try? Data(contentsOf: latest.url)) { return true }
    }
    try write(board, kind: .auto, at: now)
    for expired in existing.dropFirst(Self.limit - 1) {
      try FileManager.default.removeItem(at: expired.url)
    }
    return true
  }

  func prepareRestore(_ snapshot: Snapshot, current: Board) throws -> Board {
    var restored = try snapshot.read()
    try write(current, kind: .safety)
    let event = Activity(date: Date(), action: "恢复快照", subject: snapshot.timestamp,
      details: ["\(restored.projects.count) 个项目 · \(restored.jobs.count) 个任务"])
    restored.history = Array(([event] + (current.history ?? [])).prefix(Activity.limit))
    return restored
  }
}
