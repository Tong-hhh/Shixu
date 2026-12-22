import AppKit
import SwiftUI

let green = Color("167967")
let ink = Color("20332F")
let muted = Color("72807E")
let line = Color("E7EBE9")
#if !SCREENSHOTS
  @main struct Shixu: App {
    @StateObject var store = Store()
    var body: some Scene {
      Window("时序", id: "main") {
        Home(s: store).tint(green).preferredColorScheme(.light).environment(
          \.locale, Locale(identifier: "zh_CN"))
      }.windowStyle(.hiddenTitleBar).defaultSize(width: 1040, height: 745)
    }
  }
#endif
enum Page: Equatable {
  case date, future, unscheduled, all, longTerm
  case project(UUID)
}
struct Home: View {
  @ObservedObject var s: Store
  @AppStorage("listFontSize") private var listFontSize = 18
  var textSize: CGFloat { CGFloat(listFontSize) }
  @AppStorage("showMonthOverview") private var showMonth = false
  @State var month = day(Date())
  @State var page = Page.date
  @State var date = day(Date())
  @State var now = Date()
  @State var search = ""
  @State var job: Job?
  @State var project: Project?
  @State var clear = false
  @State private var showHistory = false
  @State private var showSnapshots = false
  @State var follow = true
  var b: Board { s.data }
  var selected: Project? { b.projects.first { page == .project($0.id) } }
  var title: String {
    switch page {
    case .date: return date == day(now) ? "今天" : "日程"
    case .longTerm: return "长期项目"
    case .unscheduled: return "未排期"
    case .all: return "全部任务"
    case .future: return "未来七天"
    case .project: return selected?.name ?? ""
    }
  }
  var list: [Entry] {
    let upcoming = nextSevenDays(after: now)
    return b.jobs.flatMap(\.entries).filter { entry in
      let j = entry.job
      guard
        search.isEmpty || j.name.localizedCaseInsensitiveContains(search)
          || j.note.localizedCaseInsensitiveContains(search)
      else { return false }
      switch page {
      case .date: return entry.start.map { day($0) == date } ?? false
      case .unscheduled: return entry.start == nil
      case .longTerm: return false
      case .all: return true
      case .future: return entry.start.map(upcoming.contains) ?? false
      case .project(let id): return j.project == id
      }
    }.sorted { $0.sortDate < $1.sortDate }
  }
  func go(_ d: Date, keepingSearch: Bool = false) {
    date = day(d)
    follow = date == day(now)
    page = .date
    if !keepingSearch { search = "" }
  }
  func create() {
    if page == .longTerm {
      project = Project(name: "", hue: b.projects.count % colors.count, longTerm: LongTermPlan())
      return
    }
    var d = page == .date ? date : day(now, page == .future ? 1 : 0)
    if page == .all && showMonth && !cal.isDate(month, equalTo: now, toGranularity: .month) {
      d = cal.dateInterval(of: .month, for: month)!.start
    }
    let current = Date()
    let t =
      d <= day(current) ? TaskTimeRules(now: current).suggestedTime : d.addingTimeInterval(32400)
    job = Job(name: "", project: selected?.id, start: page == .unscheduled ? nil : t)
  }
  func nav(_ p: Page, _ label: String, _ icon: String, _ color: Color? = nil, _ count: Int? = nil)
    -> some View
  {
    let on = page == p
    return Button {
      if p == .date {
        go(now)
      } else {
        page = p
        search = ""
      }
    } label: {
      HStack(spacing: 11) {
        if let c = color {
          Circle().fill(c).frame(width: 9, height: 9).frame(width: 18)
        } else {
          Image(systemName: icon).frame(width: 18)
        }
        Text(label).fontWeight(on ? .semibold : .regular).lineLimit(1)
        Spacer()
        if let count {
          Text("\(count)").font(.system(size: textSize - 4, weight: .medium)).foregroundStyle(
            on ? green : muted)
        }
      }.padding(.horizontal, 12).frame(height: 39).foregroundStyle(on ? green : ink)
        .background(on ? Color("D9EEE7") : .clear, in: RoundedRectangle(cornerRadius: 9))
        .contentShape(Rectangle())
    }
  }
  var sidebar: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 8) {
        Image(systemName: "checkmark.circle.fill").font(.system(size: 27)).foregroundStyle(green)
        Text("时序").font(.system(size: 23, weight: .bold)).lineLimit(1).fixedSize()
        Spacer(minLength: 0)
        Menu {
          Picker("列表字号", selection: $listFontSize) {
            ForEach([15, 16, 18, 20, 22], id: \.self) { size in
              Text(size == 18 ? "18 磅（默认）" : "\(size) 磅").tag(size)
            }
          }.pickerStyle(.inline)
        } label: {
          Label("字号", systemImage: "textformat.size")
            .font(.system(size: 14, weight: .medium)).foregroundStyle(green)
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
          .help("调整侧栏和列表字号")
      }.padding(.horizontal, 10).padding(.bottom, 26)
      nav(
        .date, "每日计划", "calendar", nil,
        b.jobs.filter { $0.occurs(on: now) && !$0.done }.count)
      nav(
        .future, "未来七天", "calendar.badge.clock", nil,
        b.unfinishedCount(in: nextSevenDays(after: now)))
      nav(.unscheduled, "未排期", "tray", nil, b.jobs.filter { $0.start == nil && !$0.done }.count)
      nav(.all, "全部任务", "square.stack.3d.up", nil, b.unfinishedCount())
      nav(.longTerm, "长期项目", "folder", nil, b.longTermProjects.count)
      Divider().padding(.vertical, 16)
      HStack {
        Text("我的项目 \(b.taskProjects.count)")
          .font(.system(size: textSize - 4, weight: .medium)).lineLimit(1)
        Spacer()
        Button {
          project = Project(name: "", hue: b.projects.count % colors.count)
        } label: {
          Image(systemName: "plus").padding(4)
        }.help("新建项目")
      }.foregroundStyle(muted).padding(.horizontal, 11)
      ScrollView {
        VStack(spacing: 3) {
          ForEach(b.taskProjects) { p in
            nav(
              .project(p.id), p.name, "", p.color,
              b.jobs.filter { $0.project == p.id && !$0.done }.count
            )
            .contextMenu { Button("编辑项目") { project = p } }
          }
        }
      }
      Button {
        showHistory = true
      } label: {
        Label("操作日志", systemImage: "clock.arrow.circlepath")
          .padding(.horizontal, 11).padding(.vertical, 8)
      }.foregroundStyle(green)
      Button {
        showSnapshots = true
      } label: {
        Label("备份快照", systemImage: s.backupError.isEmpty ? "externaldrive" : "exclamationmark.triangle")
          .padding(.horizontal, 11).padding(.vertical, 8)
      }.foregroundStyle(s.backupError.isEmpty ? green : Color.orange)
      if b.jobs.contains(where: { $0.sample }) || b.projects.contains(where: { $0.sample }) {
        Button {
          clear = true
        } label: {
          Label("清除示例数据", systemImage: "trash").font(.system(size: 14))
        }.foregroundStyle(muted).padding(12)
      }
    }.font(.system(size: textSize - 1)).padding(.horizontal, 15).padding(.top, 28).padding(
      .bottom, 16
    ).frame(
      width: 220
    ).background(Color("F3F7F5").ignoresSafeArea())
  }
  var week: some View {
    let monday = day(date, -((cal.component(.weekday, from: date) + 5) % 7))
    return HStack(spacing: 5) {
      Button {
        go(day(date, -7))
      } label: {
        Image(systemName: "chevron.left").padding(7)
      }.help("上一周")
      ForEach(0..<7, id: \.self) { i in
        let d = day(monday, i)
        let on = d == date
        Button {
          go(d)
        } label: {
          VStack(spacing: 5) {
            Text(fmt(d, "EEE")).font(.system(size: 12)).opacity(0.8)
            Text(fmt(d, "d")).font(.system(size: 19, weight: .semibold))
            Circle().fill(on ? .white : green).frame(width: 4, height: 4).opacity(
              b.jobs.contains { $0.occurs(on: d) && !$0.done } ? 1 : 0)
          }.foregroundStyle(on ? Color.white : d == day(now) ? green : ink).frame(
            maxWidth: .infinity
          ).padding(.top, 9).padding(.bottom, 6)
            .background(on ? green : Color.clear, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
      }
      Button {
        go(day(date, 7))
      } label: {
        Image(systemName: "chevron.right").padding(7)
      }.help("下一周")
    }.padding(6).background(Color("F6F8F7"), in: RoundedRectangle(cornerRadius: 16))
  }
  func summary(_ entries: [Entry]) -> some View {
    let items = Dictionary(grouping: entries.map(\.job), by: \.id).compactMap { $0.value.first }
    let done = items.filter { $0.done }.count
    let minutes = entries.filter { !$0.job.done }.reduce(0) { $0 + $1.job.minutes }
    return HStack(spacing: 12) {
      Text("任务进度").fontWeight(.semibold).foregroundStyle(ink)
      ProgressView(value: Double(done), total: Double(max(1, items.count))).frame(width: 110)
      Text("\(done) / \(items.count) 已完成")
      Spacer()
      Image(systemName: "clock")
      Text("剩余 " + durationText(minutes))
    }.font(.system(size: textSize - 2)).foregroundStyle(muted).padding(.vertical, 5)
  }
  func section(_ entry: Entry) -> String {
    guard let start = entry.start else { return "未排期" }
    if page != .date { return fmt(start, "yyyy年M月d日  EEEE") }
    return (entry.period ?? Period.at(start)).label
  }
  func timeline(_ items: [Entry]) -> some View {
    let groups = Dictionary(grouping: items, by: section)
    let keys = groups.keys.sorted { groups[$0]!.first!.sortDate < groups[$1]!.first!.sortDate }
    return ScrollView {
      LazyVStack(spacing: 9) {
        ForEach(keys, id: \.self) { k in
          HStack(spacing: 10) {
            Text(k).font(.system(size: textSize - 2, weight: .semibold)).foregroundStyle(muted)
              .fixedSize()
            Rectangle().fill(line).frame(height: 1)
          }.padding(.top, 10).padding(.bottom, 3)
          ForEach(groups[k] ?? []) { entry in
            let j = entry.job
            JobRow(
              textSize: textSize, entry: entry, p: b.projects.first { $0.id == j.project },
              now: now, edit: { job = j },
              save: s.put)
          }
        }
        if items.isEmpty {
          VStack(spacing: 14) {
            Image(systemName: "calendar.badge.plus").font(.largeTitle).foregroundStyle(green)
            Text(search.isEmpty ? "还没有任务" : "没有匹配的任务").foregroundStyle(muted)
            if search.isEmpty { Button("＋ 添加任务", action: create).foregroundStyle(green) }
          }.font(.system(size: textSize)).padding(.top, 64)
        }
      }.padding(.bottom, 20)
    }
  }
  var longTermList: some View {
    let projects = b.longTermProjects.filter {
      search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)
    }
    return ScrollView {
      LazyVStack(spacing: 9) {
        ForEach(projects) { p in
          Button {
            project = p
          } label: {
            HStack(spacing: 12) {
              Circle().fill(p.color).frame(width: 10, height: 10)
              Text(p.name).font(.system(size: textSize, weight: .medium))
              Spacer()
              if let month = p.longTerm?.month {
                Text(month.label).font(.system(size: textSize - 3)).foregroundStyle(muted)
                  .fixedSize()
              }
              Image(systemName: "pencil").foregroundStyle(muted)
            }.padding(16).contentShape(Rectangle())
              .overlay(RoundedRectangle(cornerRadius: 12).stroke(line))
          }.help("编辑长期项目")
        }
        if projects.isEmpty {
          VStack(spacing: 14) {
            Image(systemName: "folder").font(.largeTitle).foregroundStyle(green)
            Text(search.isEmpty ? "还没有长期项目" : "没有匹配的项目").foregroundStyle(muted)
            if search.isEmpty { Button("＋ 添加长期项目", action: create).foregroundStyle(green) }
          }.padding(.top, 64)
        }
      }.padding(1)
    }
  }
  var body: some View {
    HStack(spacing: 0) {
      sidebar
      VStack(alignment: .leading, spacing: 17) {
        HStack(spacing: 12) {
          Text(title).font(.system(size: 28, weight: .bold)).lineLimit(1)
          if page == .date {
            ScheduleField(
              value: Binding(get: { date }, set: { go($0) }), includeTime: false, compact: true)
            if date != day(now) { Button("今天") { go(now) }.foregroundStyle(green) }
          }
          if page == .all {
            Picker("显示方式", selection: $showMonth) {
              Text("列表").tag(false)
              Text("月历").tag(true)
            }.labelsHidden().pickerStyle(.segmented).frame(width: 132)
          }
          if let p = selected {
            Button {
              project = p
            } label: {
              Image(systemName: "pencil").padding(5)
            }
          }
          Spacer()
          HStack {
            Image(systemName: "magnifyingglass")
            TextField(page == .all && showMonth ? "搜索任务" : "搜索当前列表", text: $search).textFieldStyle(
              .plain
            ).frame(width: 92)
            if !search.isEmpty {
              Button {
                search = ""
              } label: {
                Image(systemName: "xmark.circle.fill")
              }
            }
          }.foregroundStyle(muted).padding(9).background(
            Color("F5F7F6"), in: RoundedRectangle(cornerRadius: 9))
          Button(action: create) {
            Label(page == .longTerm ? "新建长期项目" : "新建任务", systemImage: "plus").fontWeight(.medium)
              .padding(.horizontal, 14).frame(
                height: 36
              ).foregroundStyle(.white).background(green, in: RoundedRectangle(cornerRadius: 9))
          }.keyboardShortcut("n")
        }
        if page == .date { week }
        if page == .longTerm {
          longTermList
        } else if page == .all && showMonth {
          MonthOverview(
            month: $month, now: now, entries: list, projects: b.taskProjects,
            textSize: textSize, openDay: { go($0, keepingSearch: true) },
            openUnscheduled: { page = .unscheduled })
        } else {
          let items = list
          summary(items)
          timeline(items)
        }
      }.padding(.horizontal, 34).padding(.top, 26).background(.white)
    }.frame(minWidth: 930, minHeight: 600).foregroundStyle(ink).buttonStyle(.plain)
      #if !SCREENSHOTS
        .onAppear {
          s.refresh()
          NSApp.activate(ignoringOtherApps: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
          now = Date()
          date = day(follow ? now : date)
          s.refresh()
        }
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { t in
          if day(t) != day(now) {
            if follow { date = day(t) }
            s.refresh()
          }
          now = t
        }
      #endif
      .sheet(isPresented: $showSnapshots) {
        SnapshotsView(store: s) { go(Date()) }
      }
      .sheet(isPresented: $showHistory) { HistoryView(store: s) }
      .sheet(item: $job) { j in
        JobEditor(s: s, j: j) { saved in
          s.put(saved)
          if page == .all && showMonth, let start = saved.start {
            month = start
          }
          if saved.start == nil && (page == .date || page == .future) {
            page = .unscheduled
            search = ""
          } else if let start = saved.start, page == .unscheduled {
            go(start)
          }
        }
      }
      .sheet(item: $project) { p in
        ProjectEditor(s: s, p: p) { id in
          page = p.longTerm != nil ? .longTerm : (id.map(Page.project) ?? .all)
          search = ""
        }
      }
      .alert("清除示例数据？", isPresented: $clear) {
        Button("取消", role: .cancel) {}
        Button("清除", role: .destructive) {
          var x = b
          x.jobs.removeAll { $0.sample }
          x.projects.removeAll { p in p.sample && !x.jobs.contains { $0.project == p.id } }
          s.save(x, action: "清除示例数据")
          go(now)
        }
      } message: {
        Text("将删除示例任务和空的示例项目，保留你新建的任务及其项目。")
      }
      .alert("时序", isPresented: Binding(get: { !s.error.isEmpty }, set: { _ in s.error = "" })) {
        Button("知道了") { s.error = "" }
      } message: {
        Text(s.error)
      }
  }
}
struct JobRow: View {
  let textSize: CGFloat
  var j: Job { entry.job }
  let entry: Entry, p: Project?, now: Date, edit: () -> Void, save: (Job, String?) -> Void
  @State var hover = false
  @State private var confirmCompletion = false
  @State private var moveConflict = false

  func move(to date: Date, action: String) {
    guard let updated = entry.moved(to: date) else {
      moveConflict = true
      return
    }
    save(updated, action)
  }

  func setDone(_ done: Bool) {
    var updated = j
    updated.done = done
    save(updated, nil)
  }

  var active: Bool {
    guard let start = entry.start, let end = entry.end else { return false }
    return !j.done && start <= now && now < end
  }
  var body: some View {
    HStack(spacing: 13) {
      VStack(alignment: .leading, spacing: 4) {
        Text(entry.period?.label ?? entry.start.map { fmt($0, "HH:mm") } ?? "待定").font(
          .system(size: textSize, weight: .semibold)
        )
        .foregroundStyle(active ? green : ink)
        if j.period == nil, let end = entry.end {
          Text(fmt(end, "HH:mm")).font(.system(size: textSize - 3)).foregroundStyle(muted)
        }
      }.monospacedDigit().frame(width: textSize * 3.2)
      RoundedRectangle(cornerRadius: 2).fill(p?.color ?? muted).frame(width: 3, height: 34)
      Button {
        if j.done {
          setDone(false)
        } else {
          confirmCompletion = true
        }
      } label: {
        Image(systemName: j.done ? "checkmark.circle.fill" : "circle").font(
          .system(size: textSize + 2)
        )
        .foregroundStyle(j.done ? green : Color("A3B3AE"))
      }.help(j.done ? "标为未完成" : "完成任务")
      Button(action: edit) {
        let name = HStack(spacing: 8) {
          Text(j.name).lineLimit(1).font(.system(size: textSize, weight: .medium)).strikethrough(
            j.done)
          if let extra = j.extraStarts { Text("\(extra.count + 1) 次").foregroundStyle(muted) }
          if j.lead >= 0 && !j.done { Image(systemName: "bell").foregroundStyle(muted) }
        }
        let details = HStack(spacing: 10) {
          if active {
            Text(j.period == nil ? "计划中" : "当前时段").foregroundStyle(green)
          } else if !j.done, let end = entry.end, end <= now {
            Text(j.extraStarts == nil || entry.start == j.times.last ? "已超时" : "已过")
              .foregroundStyle(Color("BB6440"))
          }
          if let p {
            Text(p.name).lineLimit(1).foregroundStyle(p.color).padding(.horizontal, 9).padding(
              .vertical, 5
            ).background(p.color.opacity(0.10), in: Capsule()).frame(maxWidth: 115)
          }
          Text(durationText(j.minutes)).foregroundStyle(muted).fixedSize().frame(
            minWidth: 62, alignment: .trailing)
        }.lineLimit(1)
        ViewThatFits(in: .horizontal) {
          HStack(spacing: 10) {
            name
            Spacer()
            details
          }
          VStack(alignment: .leading, spacing: 5) {
            name
            details
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }.font(.system(size: textSize - 3)).padding(.vertical, 9)
          .frame(minHeight: 52).contentShape(Rectangle())
      }
      Menu {
        Button("编辑任务", action: edit)
        if let start = entry.start {
          if j.period == nil {
            Button("延后 15 分钟") {
              let next = Date(
                timeIntervalSince1970: floor(max(Date(), start).timeIntervalSince1970 / 60) * 60
                  + 900)
              move(to: next, action: "延后 15 分钟")
            }
          }
          Button("移到明天") {
            if let next = cal.date(
              bySettingHour: cal.component(.hour, from: start),
              minute: cal.component(.minute, from: start), second: 0, of: day(Date(), 1))
            {
              move(to: next, action: "移到明天")
            }
          }
        }
      } label: {
        Image(systemName: "ellipsis").frame(width: 24, height: 30)
      }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
    }.padding(.horizontal, 15).frame(minHeight: 26 + textSize * 2).opacity(j.done ? 0.6 : 1)
      .background(
        active ? Color("EFF9F5") : hover ? Color("F8FAF9") : .white,
        in: RoundedRectangle(cornerRadius: 12)
      )
      .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(active ? green.opacity(0.5) : line))
      .onHover { hover = $0 }
      .alert("该时间已有同一任务的安排", isPresented: $moveConflict) {
        Button("知道了", role: .cancel) {}
        Button("编辑任务", action: edit)
      } message: {
        Text("已保留「\(j.name)」的所有安排。请在编辑任务中选择其他时间。")
      }
      .alert("确认完成「\(j.name)」？", isPresented: $confirmCompletion) {
        Button("取消", role: .cancel) {}
        Button("确认完成") { setDone(true) }
      } message: {
        if j.extraStarts != nil {
          Text("这项任务的全部 \(j.times.count) 次安排都会标为已完成，后续提醒将取消。")
        } else if j.lead >= 0 {
          Text("完成后将取消这项任务的提醒。")
        }
      }
  }
}
