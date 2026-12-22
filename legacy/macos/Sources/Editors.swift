import SwiftUI

struct JobEditor: View {
  enum Mode { case exact, period, none }
  struct TimeSelection: Identifiable {
    let id = UUID()
    let original: Date?
    let initial: Date
  }
  @ObservedObject var s: Store
  @State var j: Job
  let save: (Job) -> Void
  @State private var clock = Date()
  @State private var mode: Mode
  @State private var times: [Date]
  @State private var periods: [Date]
  @State private var selection: TimeSelection?
  @State var remove = false
  @State var message = ""
  @Environment(\.dismiss) var dismiss

  init(s: Store, j: Job, save: @escaping (Job) -> Void) {
    self.s = s
    _j = State(initialValue: j)
    self.save = save
    let date =
      j.start ?? TaskTimeRules(now: Date()).suggestedTime
    _mode = State(initialValue: j.start == nil ? .none : j.period == nil ? .exact : .period)
    _times = State(initialValue: j.start == nil ? [date] : j.times)
    _periods = State(initialValue: j.period == nil ? [] : j.times)
  }
  var exists: Bool { s.data.jobs.contains { $0.id == j.id } }
  var draft: Job {
    var result = j
    result.name = j.name.trimmingCharacters(in: .whitespacesAndNewlines)
    result.sample = false
    switch mode {
    case .none: result.schedule([])
    case .period: result.schedulePeriods(periods)
    case .exact: result.schedule(times)
    }
    return result
  }
  var conflict: Job? {
    let intervals = draft.entries.compactMap(\.fixedInterval)
    guard !intervals.isEmpty else { return nil }
    return s.data.jobs.first { other in
      other.id != j.id && !other.done
        && other.entries.contains { entry in
          guard let interval = entry.fixedInterval else { return false }
          return intervals.contains { $0.start < interval.end && $0.end > interval.start }
        }
    }
  }
  var displayedTimes: [Date] { mode == .period ? periods : times }

  func choose(_ date: Date, replacing old: Date?) {
    message = ""
    guard TaskTimeRules(now: Date()).allows(date, asPeriod: mode == .period) else {
      message = "这个时间已过，请重新选择。"
      return
    }
    var dates = displayedTimes
    if date != old && dates.contains(date) {
      message = mode == .period ? "当天已添加这个时段，请选择其他时段。" : "这个时间已经添加，请选择其他时间。"
      return
    }
    if let old {
      guard let i = dates.firstIndex(of: old) else { return }
      dates[i] = date
    } else {
      dates.append(date)
    }
    if mode == .period { periods = dates.sorted() } else { times = dates.sorted() }
  }
  func periodPicker(for date: Date) -> some View {
    Picker(
      "执行时段",
      selection: Binding(
        get: { Period.at(date) },
        set: { choose($0.beginning(date), replacing: date) }
      )
    ) {
      ForEach(Period.allCases, id: \.self) { option in
        let start = option.beginning(date)
        let expired = !TaskTimeRules(now: clock).allows(start, asPeriod: true)
        Text(option.label).tag(option).disabled(
          expired || (start != date && periods.contains(start)))
      }
    }.labelsHidden().frame(width: 105)
  }
  var timeList: some View {
    VStack(alignment: .leading, spacing: 6) {
      ScrollViewReader { proxy in
        ScrollView {
          VStack(alignment: .leading, spacing: 4) {
            ForEach(displayedTimes, id: \.self) { date in
              HStack {
                Button {
                  selection = TimeSelection(original: date, initial: date)
                } label: {
                  HStack {
                    Image(systemName: "calendar").foregroundStyle(green)
                    Text(fmt(date, "yyyy年M月d日 EEEE"))
                    if mode == .exact {
                      Text(fmt(date, "HH:mm")).monospacedDigit().bold().foregroundStyle(green)
                    }
                    Image(systemName: "chevron.down").font(.system(size: 14)).foregroundStyle(muted)
                  }.padding(.horizontal, 12).frame(height: 44)
                    .background(Color("F1F6F4"), in: RoundedRectangle(cornerRadius: 9))
                }.buttonStyle(.plain)
                if mode == .period { periodPicker(for: date) }
                if displayedTimes.count > 1 {
                  Button {
                    if mode == .period {
                      periods.removeAll { $0 == date }
                    } else {
                      times.removeAll { $0 == date }
                    }
                    message = ""
                  } label: {
                    Image(systemName: "minus.circle").font(.system(size: 21)).foregroundStyle(muted)
                  }.buttonStyle(.plain).help(mode == .period ? "移除这个时段" : "移除这个时间")
                }
                Spacer()
              }
            }
          }
        }.frame(height: CGFloat(min(displayedTimes.count, 3) * 48))
          .onChange(of: displayedTimes) { previous, current in
            if let added = current.first(where: { !previous.contains($0) }) {
              proxy.scrollTo(added, anchor: .center)
            }
          }
      }
      Button {
        guard let last = displayedTimes.last else { return }
        if mode == .period {
          let now = Date()
          choose(
            max(Period.at(last).nextStart(after: last), Period.at(now).beginning(now)),
            replacing: nil)
        } else {
          let next = last.addingTimeInterval(Double(max(j.minutes, 60)) * 60)
          selection = TimeSelection(original: nil, initial: next)
        }
      } label: {
        Label(mode == .period ? "添加时段" : "添加时间", systemImage: "plus.circle").foregroundStyle(green)
      }.buttonStyle(.plain)
    }
  }
  @ViewBuilder var scheduling: some View {
    GridRow {
      Text("排期方式")
      Picker("排期方式", selection: $mode) {
        Text("不设时间").tag(Mode.none)
        Text("具体时间").tag(Mode.exact)
        Text("只选时段").tag(Mode.period)
      }.labelsHidden().pickerStyle(.segmented).onChange(of: mode) { _, newMode in
        message = ""
        if newMode == .period && periods.isEmpty {
          let now = Date()
          periods = Period.starts(for: times.map { max($0, now) })
        }
      }
    }
    if mode != .none {
      GridRow(alignment: .top) {
        Text(mode == .period ? "执行时段" : "开始时间").padding(.top, 9)
        timeList
      }
    }
    GridRow {
      Text(mode != .none && displayedTimes.count > 1 ? "每次耗时" : "预计耗时")
      HStack {
        Picker("小时", selection: $j.durationHours) {
          ForEach(0...12, id: \.self) { hour in Text("\(hour) 小时").tag(hour) }
        }.labelsHidden().frame(width: 114)
        Picker("分钟", selection: $j.durationMinutes) {
          ForEach(Array(stride(from: 0, through: 55, by: 5)), id: \.self) { minute in
            Text("\(minute) 分钟").tag(minute).disabled(j.durationHours == 0 && minute == 0)
          }
        }.labelsHidden().frame(width: 114).disabled(j.durationHours == 12)
        Spacer()
        if mode == .exact && times.count == 1 {
          Button("查找当天空档") {
            let from = cal.isDateInToday(times[0]) ? Date() : day(times[0])
            if let t = s.data.slot(from: from, length: j.minutes, skip: j.id) {
              times = [t]
              message = "建议从 " + fmt(t, "HH:mm") + " 开始，保存后生效"
            } else {
              message = "当天 09:00 至 21:00 没有足够的空档"
            }
          }.disabled(day(times[0]) < day(Date()))
        }
      }
    }
    if mode != .none {
      GridRow {
        Text("系统提醒")
        Picker("", selection: $j.lead) {
          Text("不提醒").tag(-1)
          Text(mode == .period ? "时段开始时" : "每次开始时").tag(0)
          ForEach([5, 10, 15, 30, 60], id: \.self) { n in Text("提前 \(n) 分钟").tag(n) }
        }.labelsHidden()
      }
    }
  }
  @ViewBuilder var details: some View {
    if mode == .none {
      Text("任务将列在「未排期」中，之后可随时安排时间。").foregroundStyle(muted)
    } else if mode == .period, periods.count == 1, let entry = draft.entries.first,
      let start = entry.start,
      let end = entry.end
    {
      let until = entry.period == .evening ? "24:00" : fmt(end, "HH:mm")
      let detail = entry.alarm.map { "，提醒于 " + fmt($0, "M月d日 EEEE HH:mm") } ?? "，不占用具体时间"
      Text("时段 " + fmt(start, "HH:mm") + " – " + until + detail).foregroundStyle(muted)
    } else if mode == .period {
      Text("共 \(periods.count) 个时段，勾选一次即全部完成。").foregroundStyle(muted)
    } else if times.count > 1 {
      Text("共 \(times.count) 次安排，勾选一次即全部完成。").foregroundStyle(muted)
      if zip(times, times.dropFirst()).contains(where: {
        $1.timeIntervalSince($0) < Double(j.minutes * 60)
      }) {
        Text("部分安排的时间重叠，仍可保存。").foregroundStyle(.orange)
      }
    }
    if draft.hasNewPastTimes(comparedTo: exists ? j : nil, now: clock) {
      Text("有新选的时间已过，请重新选择。").foregroundStyle(.orange)
    } else if !message.isEmpty {
      Text(message).foregroundStyle(green)
    }
    if let c = conflict, !j.done { Text("与「\(c.name)」时间重叠，仍可保存。").foregroundStyle(.orange) }
    if draft.entries.compactMap(\.alarm).contains(where: { $0 <= Date() }) {
      Text("已过提醒时间的安排不会发送通知。").foregroundStyle(.orange)
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text(exists ? "编辑任务" : "新建任务").font(.system(size: 24, weight: .bold))
      TextField("任务名称", text: $j.name).font(.system(size: 21)).textFieldStyle(.roundedBorder)
      Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 14) {
        GridRow {
          Text("所属项目")
          Picker("", selection: $j.project) {
            Text("无项目").tag(nil as UUID?)
            ForEach(s.data.taskProjects) { p in Text(p.name).tag(Optional(p.id)) }
          }.labelsHidden()
        }
        scheduling
      }
      VStack(alignment: .leading, spacing: 4) { details }.font(.system(size: 16))
      TextField("备注（可选）", text: $j.note, axis: .vertical).lineLimit(2...3).textFieldStyle(
        .roundedBorder)
      HStack {
        if exists { Button("删除任务", role: .destructive) { remove = true } }
        Spacer()
        Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
        Button("保存") {
          clock = Date()
          guard !draft.hasNewPastTimes(comparedTo: exists ? j : nil, now: clock) else { return }
          save(draft)
          dismiss()
        }.keyboardShortcut(.defaultAction).disabled(
          draft.name.isEmpty || (mode == .period && periods.isEmpty)
            || draft.hasNewPastTimes(comparedTo: exists ? j : nil, now: clock))
      }.controlSize(.extraLarge)
    }.onChange(of: j.minutes) { _, _ in message = "" }
      .font(.system(size: 18)).controlSize(.large).padding(26).frame(width: 600)
      .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { tick in
        if !cal.isDate(clock, equalTo: tick, toGranularity: .minute) { clock = tick }
      }
      .sheet(item: $selection) { item in
        SchedulePanel(initial: item.initial, includeTime: mode == .exact, forTask: true) { date in
          let target = mode == .period ? Period.at(date).beginning(date) : date
          choose(target, replacing: item.original)
        }
      }
      .alert(j.extraStarts == nil ? "删除这个任务？" : "删除任务及其所有时间？", isPresented: $remove) {
        Button("取消", role: .cancel) {}
        Button("删除", role: .destructive) {
          var x = s.data
          x.jobs.removeAll { $0.id == j.id }
          s.save(x)
          dismiss()
        }
      }
  }
}
struct ProjectEditor: View {
  @ObservedObject var s: Store
  @State var p: Project
  var select: (UUID?) -> Void
  @State private var hasMonth: Bool
  @State private var month: YearMonth

  init(s: Store, p: Project, select: @escaping (UUID?) -> Void) {
    self.s = s
    self._p = State(initialValue: p)
    self.select = select
    let savedMonth = p.longTerm?.month
    _hasMonth = State(initialValue: savedMonth != nil)
    // Keep the controls bound to a valid value while SwiftUI removes them.
    _month = State(initialValue: savedMonth ?? .current)
  }

  @State var remove = false
  @Environment(\.dismiss) var dismiss
  var isLongTerm: Bool { p.longTerm != nil }
  var exists: Bool { s.data.projects.contains { $0.id == p.id } }
  var body: some View {
    VStack(alignment: .leading, spacing: 24) {
      Text((exists ? "编辑" : "新建") + (isLongTerm ? "长期项目" : "项目")).font(
        .system(size: 24, weight: .bold))
      TextField("项目名称", text: $p.name).font(.system(size: 19)).textFieldStyle(.roundedBorder)
      HStack(spacing: 24) {
        ForEach(colors.indices, id: \.self) { i in
          Button {
            p.hue = i
          } label: {
            Circle().fill(Color(colors[i])).frame(width: 40, height: 40).overlay {
              if i == p.hue {
                Image(systemName: "checkmark").font(.system(size: 20, weight: .bold))
                  .foregroundStyle(.white)
              }
            }
          }.buttonStyle(.plain)
        }
      }
      if isLongTerm {
        Picker("时间", selection: $hasMonth) {
          Text("不设时间").tag(false)
          Text("指定月份").tag(true)
        }.pickerStyle(.segmented)
        if hasMonth {
          HStack {
            Stepper(month.year.description + "年", value: $month.year, in: 1...9999)
            Picker("月份", selection: $month.month) {
              ForEach(1...12, id: \.self) { m in Text("\(m)月").tag(m) }
            }.labelsHidden().frame(width: 120)
          }
        }
      }
      HStack {
        if exists { Button("删除项目", role: .destructive) { remove = true } }
        Spacer()
        Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
        Button("保存") {
          var x = s.data
          p.name = p.name.trimmingCharacters(in: .whitespacesAndNewlines)
          p.sample = false
          p.longTerm?.month = hasMonth ? month : nil
          if let i = x.projects.firstIndex(where: { $0.id == p.id }) {
            x.projects[i] = p
          } else {
            x.projects.append(p)
          }
          s.save(x)
          select(p.id)
          dismiss()
        }.keyboardShortcut(.defaultAction).disabled(
          p.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }.buttonStyle(.bordered).controlSize(.extraLarge)
    }.font(.system(size: 17)).controlSize(.large).padding(30).frame(width: 420)
      .alert(isLongTerm ? "删除这个长期项目？" : "删除项目并保留其中的任务？", isPresented: $remove) {
        Button("取消", role: .cancel) {}
        Button("删除项目", role: .destructive) {
          var x = s.data
          x.projects.removeAll { $0.id == p.id }
          for i in x.jobs.indices where x.jobs[i].project == p.id { x.jobs[i].project = nil }
          s.save(x)
          select(nil)
          dismiss()
        }
      }
  }
}

struct ScheduleField: View {
  @Binding var value: Date
  let includeTime: Bool
  var compact = false
  @State private var show = false
  var body: some View {
    Button {
      show = true
    } label: {
      HStack(spacing: 9) {
        Image(systemName: "calendar").foregroundStyle(green)
        Text(fmt(value, "yyyy年M月d日 EEEE"))
        if includeTime {
          Text(fmt(value, "HH:mm")).monospacedDigit().fontWeight(.semibold).foregroundStyle(green)
        }
        Image(systemName: "chevron.down").font(.system(size: 12)).foregroundStyle(muted)
      }.font(.system(size: compact ? 15 : 18)).fixedSize()
        .padding(.horizontal, 12).frame(height: compact ? 36 : 44)
        .background(Color("F1F6F4"), in: RoundedRectangle(cornerRadius: 9))
    }.buttonStyle(.plain)
      .sheet(isPresented: $show) {
        SchedulePanel(initial: value, includeTime: includeTime) { value = $0 }
      }
  }
}

struct SchedulePanel: View {
  let includeTime: Bool
  let forTask: Bool
  @State private var clock = Date()
  var rules: TaskTimeRules { TaskTimeRules(now: clock) }
  let commit: (Date) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var selected: Date
  @State private var month: Date
  @State private var hour: Int
  @State private var minute: Int
  init(initial: Date, includeTime: Bool, forTask: Bool = false, commit: @escaping (Date) -> Void) {
    self.includeTime = includeTime
    self.forTask = forTask
    self.commit = commit
    let rules = TaskTimeRules(now: Date())
    let earliest = includeTime ? rules.firstMinute : day(rules.now)
    let date = forTask ? max(initial, earliest) : initial
    _selected = State(initialValue: day(date))
    _month = State(initialValue: cal.dateInterval(of: .month, for: date)!.start)
    _hour = State(initialValue: cal.component(.hour, from: includeTime ? date : initial))
    _minute = State(initialValue: cal.component(.minute, from: date))
  }
  var result: Date {
    let value = cal.date(bySettingHour: hour, minute: minute, second: 0, of: selected) ?? selected
    if forTask && !includeTime && cal.isDate(selected, inSameDayAs: clock) {
      return Period.at(max(value, clock)).beginning(selected)
    }
    return value
  }
  func available(_ d: Date) -> Bool {
    !forTask || rules.allowsDay(d, includeTime: includeTime)
  }
  func choose(_ d: Date) {
    guard available(d) else { return }
    selected = day(d)
    month = cal.dateInterval(of: .month, for: d)!.start
    if forTask && includeTime && !rules.allowsMinute(minute, hour: hour, on: d) {
      hour = cal.component(.hour, from: rules.firstMinute)
      minute = cal.component(.minute, from: rules.firstMinute)
    }
  }
  func flip(_ step: Int) -> some View {
    Button {
      month = cal.date(byAdding: .month, value: step, to: month)!
    } label: {
      Image(systemName: step < 0 ? "chevron.left" : "chevron.right").frame(width: 34, height: 32)
        .background(Color("EFF5F2"), in: RoundedRectangle(cornerRadius: 8))
    }.accessibilityLabel(step < 0 ? "上个月" : "下个月")
  }
  func cell(_ d: Date) -> some View {
    let enabled = available(d)
    let chosen = enabled && d == selected
    let today = enabled && cal.isDateInToday(d)
    let current = cal.isDate(month, equalTo: d, toGranularity: .month)
    return Button {
      choose(d)
    } label: {
      Text(String(cal.component(.day, from: d))).font(
        .system(size: 18, weight: chosen || today ? .bold : .regular)
      )
      .foregroundStyle(
        !enabled
          ? Color.gray.opacity(0.55)
          : chosen ? Color.white : today ? green : current ? ink : muted.opacity(0.58)
      )
      .frame(width: 50, height: 42)
      .background(chosen ? green : Color.clear, in: RoundedRectangle(cornerRadius: 10))
      .overlay(RoundedRectangle(cornerRadius: 10).stroke(today && !chosen ? green : Color.clear))
      .contentShape(Rectangle())
    }.disabled(!enabled).accessibilityLabel(fmt(d, "M月d日 EEEE"))
  }
  var calendarGrid: some View {
    let start = day(month, -((cal.component(.weekday, from: month) + 5) % 7))
    return VStack(spacing: 9) {
      HStack {
        Text(fmt(month, "yyyy年M月")).font(.system(size: 19, weight: .semibold))
        Spacer()
        flip(-1)
        flip(1)
      }
      Grid(horizontalSpacing: 6, verticalSpacing: 4) {
        GridRow {
          ForEach(0..<7, id: \.self) { i in
            Text(fmt(day(start, i), "EEE")).foregroundStyle(muted).frame(height: 30)
          }
        }
        ForEach(0..<6, id: \.self) { row in
          GridRow {
            ForEach(0..<7, id: \.self) { col in cell(day(start, row * 7 + col)) }
          }
        }
      }
    }.buttonStyle(.plain)
  }
  func timeList(hours: Bool) -> some View {
    let value = hours ? $hour : $minute
    let count = hours ? 24 : 60
    let label = hours ? "时" : "分"
    return VStack(spacing: 9) {
      Text(label).fontWeight(.medium).frame(height: 32)
      ScrollViewReader { reader in
        ScrollView {
          LazyVStack(spacing: 3) {
            ForEach(0..<count, id: \.self) { i in
              let enabled =
                !forTask
                || (hours
                  ? rules.allowsHour(i, on: selected)
                  : rules.allowsMinute(i, hour: hour, on: selected))
              let on = enabled && value.wrappedValue == i
              Button {
                value.wrappedValue = i
                if forTask && hours && !rules.allowsMinute(minute, hour: i, on: selected) {
                  minute = cal.component(.minute, from: rules.firstMinute)
                }
              } label: {
                Text(String(format: "%02d", i)).monospacedDigit()
                  .font(.system(size: 19, weight: on ? .semibold : .regular))
                  .frame(width: 66, height: 39)
                  .foregroundStyle(!enabled ? Color.gray.opacity(0.55) : on ? green : ink)
                  .background(
                    on ? Color("D9EEE7") : Color.clear, in: RoundedRectangle(cornerRadius: 9)
                  )
                  .contentShape(Rectangle())
              }.disabled(!enabled).buttonStyle(.plain).id(i)
            }
          }
        }.frame(width: 78, height: 310).onAppear {
          reader.scrollTo(value.wrappedValue, anchor: .center)
        }.onChange(of: value.wrappedValue) { _, newValue in
          reader.scrollTo(newValue, anchor: .center)
        }
      }
    }
  }
  var body: some View {
    VStack(spacing: 16) {
      HStack {
        Text(fmt(selected, "yyyy年M月d日 EEEE"))
        Spacer()
        if includeTime {
          Text(fmt(result, "HH:mm")).monospacedDigit()
            .foregroundStyle(forTask && result <= clock ? muted : green)
        } else if forTask {
          Text(Period.at(result).label).foregroundStyle(green)
        }
      }.font(.system(size: 23, weight: .semibold))
      Divider()
      HStack(alignment: .top, spacing: 16) {
        calendarGrid
        if includeTime {
          Divider().frame(height: 351)
          HStack(spacing: 4) {
            timeList(hours: true)
            timeList(hours: false)
          }
        }
      }
      Divider()
      HStack {
        Button("今天") { choose(Date()) }.disabled(!available(clock))
        Button("明天") { choose(day(Date(), 1)) }
        Spacer()
        Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
        Button("确定") {
          guard !forTask || TaskTimeRules(now: Date()).allows(result, asPeriod: !includeTime) else {
            clock = Date()
            return
          }
          commit(result)
          dismiss()
        }.keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
          .disabled(forTask && !rules.allows(result, asPeriod: !includeTime))
      }.buttonStyle(.bordered).controlSize(.large)
    }.font(.system(size: 16)).foregroundStyle(ink).tint(green).padding(24).frame(
      width: includeTime ? 636 : 444
    )
    .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { tick in
      if !cal.isDate(clock, equalTo: tick, toGranularity: .minute) { clock = tick }
    }
  }
}
