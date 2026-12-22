import Foundation

// Store the labels as seen at edit time, even if a project is later renamed or removed.
struct Activity: Codable, Identifiable {
  static let limit = 500
  var id = UUID()
  let date: Date
  let action: String
  let subject: String
  let details: [String]

  var timestamp: String { fmt(date, "yyyy-MM-dd EEE HH:mm:ss") }
}

extension Board {
  func recordingChanges(from old: Board, action: String? = nil, at date: Date = Date()) -> Board {
    var result = self
    var changes = [Activity]()
    func record(_ kind: String, _ subject: String, _ details: [String]) {
      changes.append(Activity(date: date, action: action ?? kind, subject: subject, details: details))
    }
    let oldProjects = Dictionary(old.projects.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    let newProjects = Dictionary(projects.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    func plan(_ p: Project) -> String {
      guard let long = p.longTerm else { return "普通项目" }
      return long.month?.label ?? "长期项目（未指定月份）"
    }
    for p in projects {
      guard let before = oldProjects[p.id] else {
        record("新建项目", p.name, [plan(p)])
        continue
      }
      var lines = [String]()
      if before.name != p.name { lines.append("名称　\(before.name) → \(p.name)") }
      if plan(before) != plan(p) { lines.append("\(plan(before)) → \(plan(p))") }
      if before.hue != p.hue { lines.append("更改了项目颜色") }
      if !lines.isEmpty { record("编辑项目", p.name, lines) }
    }
    for p in old.projects where newProjects[p.id] == nil {
      record("删除项目", p.name, [plan(p)])
    }

    let previous = Dictionary(old.jobs.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    let currentIDs = Set(jobs.map(\.id))
    func subject(_ j: Job, in index: [UUID: Project]) -> String {
      guard let id = j.project, let p = index[id] else { return j.name }
      return "\(p.name) · \(j.name)"
    }
    func schedule(_ j: Job, excluding other: Job? = nil) -> String {
      let retained = (j.period == nil) == (other?.period == nil) ? Set(other?.times ?? []) : []
      let labels = j.times.filter { !retained.contains($0) }.map { time in
        if j.period != nil { return fmt(time, "yyyy-MM-dd EEE ") + Period.at(time).label }
        return fmt(time, "yyyy-MM-dd EEE HH:mm")
      }
      if j.start == nil { return "未排期" }
      return labels.isEmpty ? "" : labels.joined(separator: "、")
    }
    func reminder(_ n: Int) -> String {
      n < 0 ? "不提醒" : n == 0 ? "开始时" : "提前 \(n) 分钟"
    }
    for j in jobs {
      let title = subject(j, in: newProjects)
      guard let before = previous[j.id] else {
        record("新建任务", title, [schedule(j)])
        continue
      }
      var lines = [String]()
      var kind = "编辑任务"
      if before.name != j.name || before.project != j.project {
        lines.append("\(subject(before, in: oldProjects)) → \(title)")
      }
      if before.times != j.times || (before.period == nil) != (j.period == nil) {
        let removed = schedule(before, excluding: j)
        let added = schedule(j, excluding: before)
        if removed.isEmpty { lines.append("新增排期　" + added) }
        else if added.isEmpty { lines.append("移除排期　" + removed) }
        else { lines.append("\(removed) → \(added)") }
        kind = "调整排期"
      }
      if before.minutes != j.minutes {
        lines.append("时长　\(durationText(before.minutes)) → \(durationText(j.minutes))")
      }
      if before.lead != j.lead {
        lines.append("提醒　\(reminder(before.lead)) → \(reminder(j.lead))")
      }
      if before.note != j.note { lines.append("更新了备注") }
      if before.done != j.done {
        kind = j.done ? "完成任务" : "取消完成"
        lines.append(schedule(j))
      }
      if !lines.isEmpty { record(kind, title, lines) }
    }
    for j in old.jobs where !currentIDs.contains(j.id) {
      record("删除任务", subject(j, in: oldProjects), [schedule(j)])
    }
    if !changes.isEmpty {
      result.history = Array((changes + (old.history ?? [])).prefix(Activity.limit))
    }
    return result
  }
}
