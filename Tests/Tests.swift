import Foundation

@main struct Tests {
  static func main() throws {
    let d = cal.date(from: DateComponents(year: 2026, month: 12, day: 17))!
    func at(_ h: Int, _ m: Int = 0) -> Date { d.addingTimeInterval(Double(60 * h + m) * 60) }
    let p = Project(name: "项目", hue: 1)
    var a = Job(name: "第一个", project: p.id, start: at(9), minutes: 50, lead: 15)
    let b = Job(name: "第二个", project: p.id, start: at(10, 15), minutes: 30)
    var board = Board(projects: [p], jobs: [b, a])
    assert(a.alarm == at(8, 45))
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
      assert(flexible.scheduled == at(period.rawValue))
      assert(flexible.end == at(period.rawValue + 6))
      assert(flexible.alarm == at(period.rawValue, -15))
      let board = Board(jobs: [flexible])
      assert(board.slot(from: d, length: 120, skip: nil) == at(9))
      let saved = try JSONDecoder().decode(Board.self, from: JSONEncoder().encode(board))
      assert(saved.jobs[0].period == period)
    }
    print("Tests passed")
  }
}
