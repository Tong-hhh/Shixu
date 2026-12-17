import SwiftUI

struct JobEditor: View {
  @ObservedObject var s: Store
  @State var j: Job
  @State var remove = false
  @State var message = ""
  @Environment(\.dismiss) var dismiss
  var exists: Bool { s.data.jobs.contains { $0.id == j.id } }
  var conflict: Job? {
    s.data.jobs.first {
      $0.period == nil && j.period == nil && $0.id != j.id && !$0.done && $0.start < j.end
        && $0.end > j.start
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text(exists ? "编辑任务" : "新建任务").font(.system(size: 22, weight: .bold))
      TextField("任务名称", text: $j.name).font(.system(size: 19)).textFieldStyle(.roundedBorder)
      Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 16) {
        GridRow {
          Text("所属项目")
          Picker("", selection: $j.project) {
            Text("无项目").tag(nil as UUID?)
            ForEach(s.data.projects) { p in Text(p.name).tag(Optional(p.id)) }
          }.labelsHidden()
        }
        GridRow {
          Text("排期方式")
          Picker(
            "排期方式",
            selection: Binding(
              get: { j.period != nil },
              set: { flexible in
                j.period = flexible ? Period.at(j.start) : nil
                message = ""
              }
            )
          ) {
            Text("具体时间").tag(false)
            Text("只选时段").tag(true)
          }.labelsHidden().pickerStyle(.segmented)
        }
        GridRow {
          Text(j.period == nil ? "开始时间" : "执行日期")
          ScheduleField(value: $j.start, includeTime: j.period == nil).onChange(of: j.start) {
            _, _ in if !message.hasPrefix("建议从 " + fmt(j.start, "HH:mm")) { message = "" }
          }
        }
        if j.period != nil {
          GridRow {
            Text("执行时段")
            Picker("执行时段", selection: $j.period) {
              ForEach(Period.allCases, id: \.self) { period in
                Text(period.label).tag(Optional(period))
              }
            }.labelsHidden().pickerStyle(.segmented)
          }
        }
        GridRow {
          Text("预计耗时")
          HStack {
            Stepper("\(j.minutes) 分钟", value: $j.minutes, in: 5...720, step: 5).fixedSize()
            Spacer()
            if j.period == nil {
              Button("查找当天空档") {
                let from = day(j.start) == day(Date()) ? Date() : day(j.start)
                if let t = s.data.slot(from: from, length: j.minutes, skip: j.id) {
                  j.start = t
                  message = "建议从 " + fmt(t, "HH:mm") + " 开始，保存后生效"
                } else {
                  message = "当天 09:00 至 21:00 没有足够的空档"
                }
              }.disabled(day(j.start) < day(Date()))
            }
          }
        }
        GridRow {
          Text("系统提醒")
          Picker("", selection: $j.lead) {
            Text("不提醒").tag(-1)
            Text(j.period == nil ? "开始时" : "时段开始时").tag(0)
            ForEach([5, 10, 15, 30, 60], id: \.self) { n in Text("提前 \(n) 分钟").tag(n) }
          }.labelsHidden()
        }
      }
      if j.period != nil {
        let until = j.period == .evening ? "24:00" : fmt(j.end, "HH:mm")
        let detail = j.lead < 0 ? "，不占用具体时间" : "，提醒于 " + fmt(j.alarm, "M月d日 EEEE HH:mm")
        Text("时段 " + fmt(j.scheduled, "HH:mm") + " – " + until + detail).foregroundStyle(muted)
      }
      if !message.isEmpty { Text(message).foregroundStyle(green) }
      if let c = conflict, !j.done { Text("与「\(c.name)」时间重叠，仍可保存。").foregroundStyle(.orange) }
      if j.lead >= 0 && j.alarm <= Date() && !j.done {
        Text("提醒时间已过，本次不会发送通知。").foregroundStyle(.orange)
      }
      TextField("备注（可选）", text: $j.note, axis: .vertical).lineLimit(2...4).textFieldStyle(
        .roundedBorder)
      HStack {
        if exists { Button("删除任务", role: .destructive) { remove = true } }
        Spacer()
        Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
        Button("保存") {
          j.name = j.name.trimmingCharacters(in: .whitespacesAndNewlines)
          j.start = Date(timeIntervalSince1970: floor(j.scheduled.timeIntervalSince1970 / 60) * 60)
          j.sample = false
          s.put(j)
          dismiss()
        }.keyboardShortcut(.defaultAction).disabled(
          j.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
    }.font(.system(size: 16)).controlSize(.large).padding(28).frame(width: 560)
      .alert("删除这个任务？", isPresented: $remove) {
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
  @State var remove = false
  @Environment(\.dismiss) var dismiss
  var exists: Bool { s.data.projects.contains { $0.id == p.id } }
  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      Text(exists ? "编辑项目" : "新建项目").font(.title2.bold())
      TextField("项目名称", text: $p.name).textFieldStyle(.roundedBorder)
      HStack(spacing: 15) {
        ForEach(colors.indices, id: \.self) { i in
          Button {
            p.hue = i
          } label: {
            Circle().fill(Color(colors[i])).frame(width: 28, height: 28).overlay {
              if i == p.hue { Image(systemName: "checkmark").foregroundStyle(.white) }
            }
          }.buttonStyle(.plain)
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
      }
    }.padding(24).frame(width: 370)
      .alert("删除项目并保留其中的任务？", isPresented: $remove) {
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
      }.font(.system(size: compact ? 15 : 17)).fixedSize()
        .padding(.horizontal, 12).frame(height: compact ? 36 : 40)
        .background(Color("F1F6F4"), in: RoundedRectangle(cornerRadius: 9))
    }.buttonStyle(.plain)
      .sheet(isPresented: $show) {
        SchedulePanel(initial: value, includeTime: includeTime) { value = $0 }
      }
  }
}

struct SchedulePanel: View {
  let includeTime: Bool
  let commit: (Date) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var selected: Date
  @State private var month: Date
  @State private var hour: Int
  @State private var minute: Int
  init(initial: Date, includeTime: Bool, commit: @escaping (Date) -> Void) {
    self.includeTime = includeTime
    self.commit = commit
    _selected = State(initialValue: day(initial))
    _month = State(initialValue: cal.dateInterval(of: .month, for: initial)!.start)
    _hour = State(initialValue: cal.component(.hour, from: initial))
    _minute = State(initialValue: cal.component(.minute, from: initial))
  }
  var result: Date {
    cal.date(bySettingHour: hour, minute: minute, second: 0, of: selected) ?? selected
  }
  func choose(_ d: Date) {
    selected = day(d)
    month = cal.dateInterval(of: .month, for: d)!.start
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
    let chosen = d == selected
    let today = cal.isDateInToday(d)
    let current = cal.isDate(month, equalTo: d, toGranularity: .month)
    return Button {
      choose(d)
    } label: {
      Text(String(cal.component(.day, from: d))).font(
        .system(size: 18, weight: chosen || today ? .bold : .regular)
      )
      .foregroundStyle(chosen ? Color.white : today ? green : current ? ink : muted.opacity(0.58))
      .frame(width: 50, height: 42)
      .background(chosen ? green : Color.clear, in: RoundedRectangle(cornerRadius: 10))
      .overlay(RoundedRectangle(cornerRadius: 10).stroke(today && !chosen ? green : Color.clear))
      .contentShape(Rectangle())
    }.accessibilityLabel(fmt(d, "M月d日 EEEE"))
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
  func timeList(_ label: String, _ count: Int, _ value: Binding<Int>) -> some View {
    VStack(spacing: 9) {
      Text(label).fontWeight(.medium).frame(height: 32)
      ScrollViewReader { reader in
        ScrollView {
          LazyVStack(spacing: 3) {
            ForEach(0..<count, id: \.self) { i in
              let on = value.wrappedValue == i
              Button {
                value.wrappedValue = i
              } label: {
                Text(String(format: "%02d", i)).monospacedDigit()
                  .font(.system(size: 19, weight: on ? .semibold : .regular))
                  .frame(width: 66, height: 39)
                  .foregroundStyle(on ? green : ink)
                  .background(
                    on ? Color("D9EEE7") : Color.clear, in: RoundedRectangle(cornerRadius: 9)
                  )
                  .contentShape(Rectangle())
              }.buttonStyle(.plain).id(i)
            }
          }
        }.frame(width: 78, height: 310).onAppear {
          reader.scrollTo(value.wrappedValue, anchor: .center)
        }
      }
    }
  }
  var body: some View {
    VStack(spacing: 16) {
      HStack {
        Text(fmt(selected, "yyyy年M月d日 EEEE"))
        Spacer()
        if includeTime { Text(fmt(result, "HH:mm")).monospacedDigit().foregroundStyle(green) }
      }.font(.system(size: 23, weight: .semibold))
      Divider()
      HStack(alignment: .top, spacing: 16) {
        calendarGrid
        if includeTime {
          Divider().frame(height: 351)
          HStack(spacing: 4) {
            timeList("时", 24, $hour)
            timeList("分", 60, $minute)
          }
        }
      }
      Divider()
      HStack {
        Button("今天") { choose(Date()) }
        Button("明天") { choose(day(Date(), 1)) }
        Spacer()
        Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
        Button("确定") {
          commit(result)
          dismiss()
        }.keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
      }.buttonStyle(.bordered).controlSize(.large)
    }.font(.system(size: 16)).foregroundStyle(ink).tint(green).padding(24).frame(
      width: includeTime ? 636 : 444)
  }
}
