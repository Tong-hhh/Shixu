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
  case date, future, all
  case project(UUID)
}
struct Home: View {
  @ObservedObject var s: Store
  @State var page = Page.date
  @State var date = day(Date())
  @State var now = Date()
  @State var search = ""
  @State var job: Job?
  @State var project: Project?
  @State var clear = false
  @State var follow = true
  var b: Board { s.data }
  var selected: Project? { b.projects.first { page == .project($0.id) } }
  var title: String {
    switch page {
    case .date: return date == day(now) ? "今天" : "日程"
    case .all: return "全部任务"
    case .future: return "未来七天"
    case .project: return selected?.name ?? ""
    }
  }
  var list: [Job] {
    b.jobs.filter { j in
      guard
        search.isEmpty || j.name.localizedCaseInsensitiveContains(search)
          || j.note.localizedCaseInsensitiveContains(search)
      else { return false }
      switch page {
      case .date: return day(j.start) == date
      case .all: return true
      case .future: return j.start >= day(now, 1) && j.start < day(now, 8)
      case .project(let id): return j.project == id
      }
    }.sorted { $0.start < $1.start }
  }
  func go(_ d: Date) {
    date = day(d)
    follow = date == day(now)
    page = .date
    search = ""
  }
  func create() {
    let d = page == .date ? date : day(now, page == .future ? 1 : 0)
    let t =
      d == day(now)
      ? min(
        day(d, 1).addingTimeInterval(-60),
        Date(timeIntervalSince1970: ceil((Date().timeIntervalSince1970 + 60) / 900) * 900))
      : d.addingTimeInterval(32400)
    job = Job(name: "", project: selected?.id, start: t)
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
          Text("\(count)").font(.system(size: 12, weight: .medium)).foregroundStyle(
            on ? green : muted)
        }
      }.padding(.horizontal, 12).frame(height: 39).foregroundStyle(on ? green : ink)
        .background(on ? Color("D9EEE7") : .clear, in: RoundedRectangle(cornerRadius: 9))
        .contentShape(Rectangle())
    }
  }
  var sidebar: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 10) {
        Image(systemName: "checkmark.circle.fill").font(.system(size: 27)).foregroundStyle(green)
        Text("时序").font(.system(size: 21, weight: .bold))
      }.padding(.leading, 10).padding(.bottom, 26)
      nav(
        .date, "每日计划", "calendar", nil,
        b.jobs.filter { day($0.start) == day(now) && !$0.done }.count)
      nav(.future, "未来七天", "calendar.badge.clock")
      nav(.all, "全部任务", "square.stack.3d.up")
      Divider().padding(.vertical, 16)
      HStack {
        Text("我的项目").font(.system(size: 12, weight: .medium))
        Spacer()
        Button {
          project = Project(name: "", hue: b.projects.count % colors.count)
        } label: {
          Image(systemName: "plus").padding(4)
        }.help("新建项目")
      }.foregroundStyle(muted).padding(.horizontal, 11)
      ScrollView {
        VStack(spacing: 3) {
          ForEach(b.projects) { p in
            nav(
              .project(p.id), p.name, "", p.color,
              b.jobs.filter { $0.project == p.id && !$0.done }.count
            )
            .contextMenu { Button("编辑项目") { project = p } }
          }
        }
      }
      if b.jobs.contains(where: { $0.sample }) || b.projects.contains(where: { $0.sample }) {
        Button {
          clear = true
        } label: {
          Label("清除示例数据", systemImage: "trash").font(.system(size: 12))
        }.foregroundStyle(muted).padding(12)
      }
    }.font(.system(size: 14)).padding(.horizontal, 15).padding(.top, 28).padding(.bottom, 16).frame(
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
              b.jobs.contains { day($0.start) == d && !$0.done } ? 1 : 0)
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
  func summary(_ items: [Job]) -> some View {
    let done = items.filter { $0.done }.count
    let minutes = items.filter { !$0.done }.reduce(0) { $0 + $1.minutes }
    return HStack(spacing: 12) {
      Text("任务进度").fontWeight(.semibold).foregroundStyle(ink)
      ProgressView(value: Double(done), total: Double(max(1, items.count))).frame(width: 110)
      Text("\(done) / \(items.count) 已完成")
      Spacer()
      Image(systemName: "clock")
      Text("剩余 \(minutes/60) 小时 \(minutes%60) 分钟")
    }.font(.system(size: 13)).foregroundStyle(muted).padding(.vertical, 5)
  }
  func section(_ j: Job) -> String {
    if page != .date { return fmt(j.start, "yyyy年M月d日  EEEE") }
    return (j.period ?? Period.at(j.start)).label
  }
  func timeline(_ items: [Job]) -> some View {
    let groups = Dictionary(grouping: items, by: section)
    let keys = groups.keys.sorted { groups[$0]!.first!.start < groups[$1]!.first!.start }
    return ScrollView {
      LazyVStack(spacing: 9) {
        ForEach(keys, id: \.self) { k in
          HStack(spacing: 10) {
            Text(k).font(.system(size: 13, weight: .semibold)).foregroundStyle(muted).fixedSize()
            Rectangle().fill(line).frame(height: 1)
          }.padding(.top, 10).padding(.bottom, 3)
          ForEach(groups[k] ?? []) { j in
            JobRow(
              j: j, p: b.projects.first { $0.id == j.project }, now: now, edit: { job = j },
              save: s.put)
          }
        }
        if items.isEmpty {
          VStack(spacing: 14) {
            Image(systemName: "calendar.badge.plus").font(.largeTitle).foregroundStyle(green)
            Text(search.isEmpty ? "还没有任务" : "没有匹配的任务").foregroundStyle(muted)
            if search.isEmpty { Button("＋ 添加任务", action: create).foregroundStyle(green) }
          }.padding(.top, 64)
        }
      }.padding(.bottom, 20)
    }
  }
  var body: some View {
    HStack(spacing: 0) {
      sidebar
      VStack(alignment: .leading, spacing: 17) {
        HStack(spacing: 12) {
          Text(title).font(.system(size: 28, weight: .bold)).lineLimit(1)
          if page == .date {
            ScheduleField(value: Binding(get: { date }, set: go), includeTime: false, compact: true)
            if date != day(now) { Button("今天") { go(now) }.foregroundStyle(green) }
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
            TextField("搜索当前列表", text: $search).textFieldStyle(.plain).frame(width: 92)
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
            Label("新建任务", systemImage: "plus").fontWeight(.medium).padding(.horizontal, 14).frame(
              height: 36
            ).foregroundStyle(.white).background(green, in: RoundedRectangle(cornerRadius: 9))
          }.keyboardShortcut("n")
        }
        if page == .date { week }
        let items = list
        summary(items)
        timeline(items)
      }.padding(.horizontal, 34).padding(.top, 26).background(.white)
    }.frame(minWidth: 930, minHeight: 600).foregroundStyle(ink).buttonStyle(.plain)
      #if !SCREENSHOTS
        .onAppear {
          s.refresh()
          NSApp.activate(ignoringOtherApps: true)
        }
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { t in
          if day(t) != day(now) {
            if follow { date = day(t) }
            s.refresh()
          }
          now = t
        }
      #endif
      .sheet(item: $job) { j in JobEditor(s: s, j: j) }
      .sheet(item: $project) { p in
        ProjectEditor(s: s, p: p) { id in
          page = id.map(Page.project) ?? .all
          search = ""
        }
      }
      .alert("清除示例数据？", isPresented: $clear) {
        Button("取消", role: .cancel) {}
        Button("清除", role: .destructive) {
          var x = b
          x.jobs.removeAll { $0.sample }
          x.projects.removeAll { p in p.sample && !x.jobs.contains { $0.project == p.id } }
          s.save(x)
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
  let j: Job, p: Project?, now: Date, edit: () -> Void, save: (Job) -> Void
  @State var hover = false
  var active: Bool { !j.done && j.start <= now && now < j.end }
  var body: some View {
    HStack(spacing: 13) {
      VStack(alignment: .leading, spacing: 4) {
        Text(j.period?.label ?? fmt(j.start, "HH:mm")).font(.system(size: 15, weight: .semibold))
          .foregroundStyle(active ? green : ink)
        if j.period == nil {
          Text(fmt(j.end, "HH:mm")).font(.system(size: 12)).foregroundStyle(muted)
        }
      }.monospacedDigit().frame(width: 53)
      RoundedRectangle(cornerRadius: 2).fill(p?.color ?? muted).frame(width: 3, height: 34)
      Button {
        var x = j
        x.done.toggle()
        save(x)
      } label: {
        Image(systemName: j.done ? "checkmark.circle.fill" : "circle").font(.system(size: 20))
          .foregroundStyle(j.done ? green : Color("A3B3AE"))
      }.help(j.done ? "标为未完成" : "完成任务")
      Button(action: edit) {
        HStack(spacing: 10) {
          Text(j.name).lineLimit(1).font(.system(size: 15, weight: .medium)).strikethrough(j.done)
          if j.lead >= 0 && !j.done { Image(systemName: "bell").foregroundStyle(muted) }
          Spacer()
          if active {
            Text(j.period == nil ? "计划中" : "当前时段").foregroundStyle(green)
          } else if !j.done && j.end <= now {
            Text("已超时").foregroundStyle(Color("BB6440"))
          }
          if let p {
            Text(p.name).lineLimit(1).foregroundStyle(p.color).padding(.horizontal, 9).padding(
              .vertical, 5
            ).background(p.color.opacity(0.10), in: Capsule()).frame(maxWidth: 115)
          }
          Text("\(j.minutes) 分钟").foregroundStyle(muted).frame(width: 62, alignment: .trailing)
        }.font(.system(size: 12)).frame(height: 52).contentShape(Rectangle())
      }
      Menu {
        Button("编辑任务", action: edit)
        if j.period == nil {
          Button("延后 15 分钟") {
            var x = j
            x.start = Date(
              timeIntervalSince1970: floor(max(Date(), j.start).timeIntervalSince1970 / 60) * 60
                + 900)
            save(x)
          }
        }
        Button("移到明天") {
          var x = j
          x.start = cal.date(
            bySettingHour: cal.component(.hour, from: j.start),
            minute: cal.component(.minute, from: j.start), second: 0, of: day(Date(), 1))!
          save(x)
        }
      } label: {
        Image(systemName: "ellipsis").frame(width: 24, height: 30)
      }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
    }.padding(.horizontal, 15).frame(height: 62).opacity(j.done ? 0.6 : 1)
      .background(
        active ? Color("EFF9F5") : hover ? Color("F8FAF9") : .white,
        in: RoundedRectangle(cornerRadius: 12)
      )
      .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(active ? green.opacity(0.5) : line))
      .onHover { hover = $0 }
  }
}
