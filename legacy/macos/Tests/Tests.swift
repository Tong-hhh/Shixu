import Foundation

@main struct Tests {
  static func checkTimeZone(_ action: String, file: URL) throws {
    let dates = [(12, 17, 6), (12, 17, 12), (12, 18, 0), (12, 18, 18), (7, 1, 12)]
    let expected = dates.map { month, date, hour in
      cal.date(from: DateComponents(year: 2026, month: month, day: date, hour: hour))!
    }.sorted()
    if action == "write" {
      var task = Job(name: "跨时区", start: nil, lead: 15)
      task.schedulePeriods(expected)
      var legacy = task
      legacy.periodTimeZoneID = nil
      var exact = task
      exact.schedule(expected)
      assert(exact.periodTimeZoneID == nil)
      // Only the new format can describe DST transitions in the original zone.
      let samples =
        cal.timeZone.identifier == "Asia/Hong_Kong" ? [task, legacy, exact] : [task, exact]
      try JSONEncoder().encode(samples).write(to: file)
      return
    }
    var jobs = try JSONDecoder().decode([Job].self, from: Data(contentsOf: file))
    for i in jobs.indices { jobs[i].rememberLegacyPeriodZone() }
    for task in jobs.dropLast() {
      assert(task.times == expected)
      assert(task.entries.map(\.period) == [.afternoon, .morning, .afternoon, .dawn, .evening])
      assert(task.entries.compactMap(\.alarm) == expected.map { $0.addingTimeInterval(-900) })
      assert(
        task.entries[1].moved(to: expected[3])?.times.contains(
          Period.morning.beginning(expected[3])) == true)
    }
    assert(jobs.last!.times == [jobs[0].start!] + (jobs[0].extraStarts ?? []))
    print("Cross-zone checks passed in \(cal.timeZone.identifier)")
  }

  static func checkHistory() throws {
    let empty = try JSONDecoder().decode(Board.self, from: Data(#"{"projects":[],"jobs":[]}"#.utf8))
    assert(empty.history == nil)
    let project = Project(name: "学习", hue: 0)
    let saturday = cal.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12))!
    var job = Job(name: "考试", project: project.id)
    job.schedulePeriods([saturday, Period.evening.beginning(saturday)])
    let original = Board(projects: [project], jobs: [job]).recordingChanges(from: empty)
    assert(original.history?.map(\.action) == ["新建项目", "新建任务"])
    var changed = original
    changed.jobs[0] = job.entries[0].moved(to: day(saturday, 1).addingTimeInterval(43200))!
    let moved = changed.recordingChanges(from: original, action: "移到明天", at: saturday)
    let log = moved.history!.first!
    assert(log.subject == "学习 · 考试" && log.action == "移到明天")
    assert(log.details == ["2026-12-19 周六 下午 → 2026-12-20 周日 下午"])
    let loaded = try JSONDecoder().decode(Board.self, from: JSONEncoder().encode(moved))
    assert(loaded.history?.first?.date == saturday)
    assert(loaded.recordingChanges(from: loaded).history?.count == 3)
    var done = loaded
    done.jobs[0].done = true
    done.jobs[0].note = "private"
    let completed = done.recordingChanges(from: loaded)
    assert(completed.history?.first?.action == "完成任务")
    assert(!completed.history!.first!.details.joined().contains("private"))
    var renamed = completed
    renamed.projects[0].name = "复习"
    let updated = renamed.recordingChanges(from: completed)
    assert(updated.history?.first?.action == "编辑项目")
    assert(updated.history?[1].subject == "学习 · 考试")
    var full = updated
    full.history = Array(repeating: log, count: Activity.limit)
    let removed = empty.recordingChanges(from: full)
    assert(removed.history?.count == Activity.limit)
    assert(removed.history?[1].action == "删除任务")
    assert(removed.history?[1].details.first?.contains("周六 晚上") == true)
  }

  static func checkSnapshots() throws {
    let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: temp) }
    let archive = SnapshotArchive(directory: temp)
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let project = Project(name: "学习", hue: 2)
    var job = Job(name: "考试", project: project.id, note: "复习")
    job.schedulePeriods([now, day(now, 1)])
    let board = Board(projects: [project], jobs: [job]).recordingChanges(from: Board())
    try archive.automatic(board, frequency: .off, at: now)
    var items = try archive.list()
    assert(items.isEmpty)
    try archive.automatic(board, frequency: .fiveMinutes, at: now)
    var changed = board
    changed.jobs[0].name = "期末考试"
    let early = try archive.automatic(changed, frequency: .fiveMinutes, at: now.addingTimeInterval(299))
    assert(!early)
    items = try archive.list()
    assert(items.count == 1)
    let due = try archive.automatic(changed, frequency: .fiveMinutes, at: now.addingTimeInterval(300))
    assert(due)
    try archive.automatic(changed, frequency: .fiveMinutes, at: now.addingTimeInterval(600))
    items = try archive.list()
    assert(items.count == 2)
    let manual = try archive.write(board, kind: .manual, at: now)
    let preview = try manual.read()
    assert(preview.history == nil && preview.jobs.first?.times == job.times)
    let restored = try archive.prepareRestore(manual, current: changed)
    assert(restored.jobs.first?.name == "考试" && restored.jobs.first?.note == "复习")
    assert(restored.history?.first?.action == "恢复快照" && restored.history?.count == 3)
    for i in 0...SnapshotArchive.limit {
      changed.jobs[0].name = String(i)
      try archive.automatic(changed, frequency: .onSave, at: now.addingTimeInterval(Double(700 + i)))
    }
    items = try archive.list()
    assert(items.filter { $0.kind == .auto }.count == SnapshotArchive.limit)
    assert(items.contains(manual))
    let safety = try items.first { $0.kind == .safety }!.read()
    assert(safety.jobs.first?.name == "期末考试")
    try Data("invalid".utf8).write(to: manual.url)
    do {
      _ = try archive.prepareRestore(manual, current: changed)
      assertionFailure("Corrupt snapshot accepted")
    } catch is DecodingError {}
  }

  static func main() throws {
    let fixture = URL(fileURLWithPath: "../../tests/fixtures/board.json")
    let sharedBoard = try JSONDecoder().decode(Board.self, from: Data(contentsOf: fixture))
    assert(sharedBoard.longTermProjects.first?.longTerm?.month == YearMonth(year: 2027, month: 6))
    assert(sharedBoard.jobs[0].project == sharedBoard.projects[0].id)
    assert(sharedBoard.jobs[0].times.map { fmt($0, "yyyy-MM-dd HH:mm") }
      == ["2026-12-17 06:00", "2026-12-18 00:00"])
    assert(sharedBoard.jobs[1].times.map { Int($0.timeIntervalSince1970) }
      == [1797469200, 1797476400])
    assert(sharedBoard.history?.first?.subject == "复习")
    try checkHistory()
    if CommandLine.arguments.count == 1 { try checkSnapshots() }
    if CommandLine.arguments.count == 3 {
      try checkTimeZone(
        CommandLine.arguments[1], file: URL(fileURLWithPath: CommandLine.arguments[2]))
      return
    }
    let d = cal.date(from: DateComponents(year: 2026, month: 12, day: 17))!
    func at(_ h: Int, _ m: Int = 0) -> Date { d.addingTimeInterval(Double(60 * h + m) * 60) }
    let rules = TaskTimeRules(now: at(14, 23).addingTimeInterval(35))
    assert(!rules.allowsDay(day(d, -1), includeTime: false))
    assert(rules.allowsDay(d, includeTime: true))
    assert(!rules.allowsHour(13, on: d) && rules.allowsHour(14, on: d))
    assert(!rules.allowsMinute(23, hour: 14, on: d))
    assert(rules.allowsMinute(24, hour: 14, on: d))
    assert(rules.allowsMinute(0, hour: 15, on: d))
    assert(rules.allowsMinute(0, hour: 0, on: day(d, 1)))
    assert(!rules.allows(at(6), asPeriod: true) && rules.allows(at(12), asPeriod: true))
    assert(!TaskTimeRules(now: at(12)).allows(at(6), asPeriod: true))
    assert(TaskTimeRules(now: at(14, 59)).firstMinute == at(15))
    assert(TaskTimeRules(now: at(23, 58)).suggestedTime == at(23, 59))
    let late = TaskTimeRules(now: at(23, 59))
    assert(!late.allowsDay(d, includeTime: true) && late.allowsDay(d, includeTime: false))
    assert(late.suggestedTime == day(d, 1))
    let old = Job(name: "历史任务", start: at(8))
    var revised = old
    revised.schedule([at(8), at(16)])
    assert(!revised.hasNewPastTimes(comparedTo: old, now: rules.now))
    assert(revised.hasNewPastTimes(comparedTo: nil, now: rules.now))
    revised.schedule([at(8), at(10)])
    assert(revised.hasNewPastTimes(comparedTo: old, now: rules.now))
    revised.schedulePeriods([at(12), at(18)])
    assert(!revised.hasNewPastTimes(comparedTo: old, now: rules.now))
    var timed = Job(name: "耗时", start: at(9))
    timed.durationHours = 1
    assert(timed.minutes == 90 && timed.entries[0].end == at(10, 30))
    assert(durationText(timed.minutes) == "1 小时 30 分钟")
    timed.durationMinutes = 0
    assert(durationText(timed.minutes) == "1 小时")
    timed.durationHours = 0
    assert(durationText(timed.minutes) == "5 分钟")
    timed.durationHours = 12
    assert(timed.minutes == 720 && timed.durationMinutes == 0)
    let p = Project(name: "项目", hue: 1)
    var a = Job(name: "第一个", project: p.id, start: at(9), minutes: 50, lead: 15)
    let b = Job(name: "第二个", project: p.id, start: at(10, 15), minutes: 30)
    var board = Board(projects: [p], jobs: [b, a])
    assert(a.entries[0].alarm == at(8, 45))
    assert(board.slot(from: d, length: 30, skip: nil) == at(10, 45))
    assert(board.slot(from: d, length: 15, skip: nil) == at(10))
    assert(board.slot(from: d, length: 60, skip: a.id) == at(9))
    assert(board.slot(from: at(20, 31), length: 30, skip: nil) == nil)
    a.done = true
    board.jobs[1] = a
    let copy = try JSONDecoder().decode(Board.self, from: JSONEncoder().encode(board))
    assert(copy.jobs[1].done && copy.jobs[1].project == copy.projects.first?.id)
    assert(copy.slot(from: d, length: 30, skip: nil) == at(9))
    assert(copy.jobs[0].period == nil)
    for h in 0..<24 { assert(Period.at(at(h)).rawValue == h / 6 * 6) }
    for period in Period.allCases {
      let flexible = Job(name: "时段", start: at(8), lead: 15, period: period)
      assert(flexible.entries[0].start == at(period.rawValue))
      assert(flexible.entries[0].end == at(period.rawValue + 6))
      assert(flexible.entries[0].alarm == at(period.rawValue, -15))
      let board = Board(jobs: [flexible])
      assert(board.slot(from: d, length: 120, skip: nil) == at(9))
      let saved = try JSONDecoder().decode(Board.self, from: JSONEncoder().encode(board))
      assert(saved.jobs[0].period == period)
    }
    var flexible = Job(name: "跨天时段", start: nil, lead: 15)
    let tomorrow = day(d, 1)
    flexible.schedulePeriods([at(14), at(9), at(10), Period.evening.beginning(tomorrow)])
    let stored = try JSONDecoder().decode(Job.self, from: JSONEncoder().encode(flexible))
    assert(stored.times == [at(6), at(12), Period.evening.beginning(tomorrow)])
    assert(stored.entries.map(\.period) == [.morning, .afternoon, .evening])
    assert(stored.entries.compactMap(\.end) == [at(12), at(18), day(d, 2)])
    assert(stored.entries.compactMap(\.alarm) == stored.times.map { $0.addingTimeInterval(-900) })
    assert(Set(stored.entries.map(\.id)).count == 3)
    assert(stored.entries.allSatisfy { $0.fixedInterval == nil })
    assert(Board(jobs: [stored]).unfinishedCount() == 1)
    let shifted = stored.entries[0].moved(to: tomorrow)!
    assert(
      shifted.times == [
        at(12), Period.morning.beginning(tomorrow), Period.evening.beginning(tomorrow),
      ])
    assert(shifted.entries.map(\.period) == [.afternoon, .morning, .evening])
    flexible.done = true
    assert(flexible.entries.allSatisfy { $0.alarm == nil })
    flexible.schedule([])
    assert(flexible.period == nil && flexible.extraStarts == nil && flexible.start == nil)
    var multi = Job(name: "多次安排", project: p.id, start: nil, minutes: 30, lead: 10)
    multi.schedule([at(10), at(9), at(9), day(d, 1)])
    assert(multi.times == [at(9), at(10), day(d, 1)])
    assert(multi.occurs(on: d) && multi.occurs(on: day(d, 1)))
    assert(Set(multi.entries.map(\.id)).count == 3)
    assert(multi.entries.compactMap(\.alarm) == [at(8, 50), at(9, 50), at(23, 50)])
    var clash = Job(name: "快捷改期", start: nil)
    clash.schedule([at(9), at(9, 15), at(9).addingTimeInterval(86400)])
    assert(clash.entries[0].moved(to: at(9, 15)) == nil)
    assert(clash.entries[0].moved(to: at(9, 15).addingTimeInterval(10)) == nil)
    assert(clash.entries[0].moved(to: at(9).addingTimeInterval(86400)) == nil)
    assert(clash.entries[0].moved(to: at(9, 30))?.times.count == 3)
    clash.schedulePeriods([at(9), Period.morning.beginning(tomorrow)])
    assert(clash.entries[0].moved(to: tomorrow) == nil)
    assert(clash.entries[0].moved(to: day(d, 2))?.times.count == 2)
    let planned = Board(jobs: [multi])
    assert(planned.slot(from: d, length: 45, skip: nil) == at(10, 30))
    assert(planned.slot(from: d, length: 45, skip: multi.id) == at(9))
    let moved = multi.entries[1].moved(to: at(8))!
    assert(moved.times == [at(8), at(9), day(d, 1)] && moved.id == multi.id)
    multi.done = true
    let savedMulti = try JSONDecoder().decode(Job.self, from: JSONEncoder().encode(multi))
    assert(
      savedMulti.times == multi.times
        && savedMulti.entries.allSatisfy { $0.job.done && $0.alarm == nil })
    multi.done = false
    multi.schedule([])
    let pending = try JSONDecoder().decode(Job.self, from: JSONEncoder().encode(multi))
    assert(pending.start == nil && pending.times.isEmpty && pending.lead == -1)
    assert(
      pending.entries.count == 1 && pending.entries[0].end == nil && pending.entries[0].alarm == nil
    )
    assert(
      !pending.occurs(on: d) && Board(jobs: [pending]).slot(from: d, length: 60, skip: nil) == at(9)
    )
    multi.schedulePeriods([at(11)])
    assert(multi.times == [at(6)] && multi.extraStarts == nil)
    multi.schedule([at(10), at(11)])
    assert(multi.period == nil && multi.times == [at(10), at(11)])
    for (year, month, weeks) in [(2021, 2, 4), (2024, 2, 5), (2026, 8, 6), (2026, 12, 5)] {
      let first = cal.date(from: DateComponents(year: year, month: month, day: 1))!
      let grid = monthDays(containing: first)
      assert(grid.count == weeks * 7 && cal.component(.weekday, from: grid[0]) == 2)
      assert(grid.enumerated().allSatisfy { day(grid[0], $0.offset) == $0.element })
      let inMonth = grid.filter { cal.isDate($0, equalTo: first, toGranularity: .month) }
      assert(
        inMonth.first == first
          && inMonth.count == cal.range(of: .day, in: .month, for: first)!.count)
    }
    let week = nextSevenDays(after: at(14))
    multi.schedule([at(9), day(d, 1), day(d, 7)])
    var counts = Board(jobs: [
      multi, pending, Job(name: "今天", start: at(23)),
      Job(name: "最后一天", start: day(d, 8).addingTimeInterval(-60)),
      Job(name: "第八天", start: day(d, 8)), Job(name: "已完成", start: day(d, 2), done: true),
    ])
    assert(counts.unfinishedCount() == 5)
    assert(counts.unfinishedCount(in: week) == 2)
    counts.jobs[0].done = true
    assert(counts.unfinishedCount() == 4)
    assert(counts.unfinishedCount(in: week) == 1)
    let legacy = """
      {"projects":[{"id":"\(p.id)","name":"项目","hue":1,"sample":false}],"jobs":[]}
      """
    var plans = try JSONDecoder().decode(Board.self, from: Data(legacy.utf8))
    let target = YearMonth(year: 2028, month: 2)
    plans.projects.append(Project(name: "学习", hue: 0, longTerm: LongTermPlan()))
    plans.projects.append(Project(name: "旅行", hue: 2, longTerm: LongTermPlan(month: target)))
    let restored = try JSONDecoder().decode(Board.self, from: JSONEncoder().encode(plans))
    assert(restored.taskProjects.map { $0.id } == [p.id])
    assert(restored.longTermProjects.count == 2 && restored.jobs.isEmpty)
    assert(restored.longTermProjects[0].longTerm?.month == nil)
    assert(restored.longTermProjects[1].longTerm?.month == target)
    assert(target.label == "2028年2月")
    print("Tests passed")
  }
}
