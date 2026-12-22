import SwiftUI

struct MonthOverview: View {
  @Binding var month: Date
  let now: Date
  let entries: [Entry]
  let projects: [Project]
  let textSize: CGFloat
  let openDay: (Date) -> Void
  let openUnscheduled: () -> Void

  func arrow(_ step: Int) -> some View {
    Button {
      let first = cal.dateInterval(of: .month, for: month)!.start
      month = cal.date(byAdding: .month, value: step, to: first)!
    } label: {
      Image(systemName: step < 0 ? "chevron.left" : "chevron.right")
        .frame(width: 30, height: 30).background(
          Color("F1F6F4"), in: RoundedRectangle(cornerRadius: 7))
    }.help(step < 0 ? "上个月" : "下个月")
  }

  var body: some View {
    let dates = monthDays(containing: month)
    let grouped = Dictionary(grouping: entries) { $0.start.map { day($0) } }
    let colors = Dictionary(uniqueKeysWithValues: projects.map { ($0.id, $0.color) })
    VStack(spacing: 10) {
      HStack(spacing: 10) {
        Text(fmt(month, "yyyy年M月")).font(.system(size: 21, weight: .semibold))
        arrow(-1)
        arrow(1)
        Button("本月") { month = day(now) }.foregroundStyle(green)
        Spacer()
        Button {
          openUnscheduled()
        } label: {
          Label("未排期 \(grouped[nil]?.count ?? 0)", systemImage: "tray")
        }.foregroundStyle(green)
      }.font(.system(size: textSize - 2))
      HStack(spacing: 4) {
        ForEach(Array(dates.prefix(7)), id: \.self) { date in
          Text(fmt(date, "EEE")).font(.system(size: textSize - 3, weight: .medium))
            .foregroundStyle(muted).frame(maxWidth: .infinity)
        }
      }
      GeometryReader { bounds in
        let rows = dates.count / 7
        let height = (bounds.size.height - CGFloat(rows - 1) * 4) / CGFloat(rows)
        let width = (bounds.size.width - 24) / 7
        VStack(spacing: 4) {
          ForEach(0..<rows, id: \.self) { row in
            HStack(spacing: 4) {
              ForEach(0..<7, id: \.self) { column in
                let date = dates[row * 7 + column]
                cell(date, items: grouped[date] ?? [], colors: colors, width: width, height: height)
              }
            }
          }
        }
      }
    }.padding(.bottom, 18)
  }

  func cell(_ date: Date, items: [Entry], colors: [UUID: Color], width: CGFloat, height: CGFloat)
    -> some View
  {
    let today = cal.isDate(date, inSameDayAs: now)
    let current = cal.isDate(date, equalTo: month, toGranularity: .month)
    let size = min(16, textSize - 4)
    let limit = max(1, Int((height - 38) / (size + 6)))
    let tooltip = items.prefix(8).map { item in
      let time = item.period?.label ?? item.start.map { fmt($0, "HH:mm") } ?? ""
      return time + "  " + item.job.name
    }.joined(separator: "\n")
    return Button {
      openDay(date)
    } label: {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 2) {
          Text(String(cal.component(.day, from: date)))
            .font(.system(size: textSize - 2, weight: .semibold))
            .foregroundStyle(today ? .white : current ? ink : muted)
            .frame(width: 30, height: 30).background(today ? green : Color.clear, in: Circle())
          Spacer(minLength: 0)
          if items.count > limit {
            Text("+\(items.count - limit)").font(.system(size: 12, weight: .medium))
              .foregroundStyle(green)
          }
        }
        ForEach(items.prefix(limit)) { item in
          let color = item.job.done ? muted : item.job.project.flatMap { colors[$0] } ?? green
          Text(item.job.name).font(.system(size: size, weight: .medium))
            .lineLimit(1).strikethrough(item.job.done).foregroundStyle(item.job.done ? muted : ink)
            .padding(.horizontal, 4).frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: size + 4).background(
              color.opacity(0.16), in: RoundedRectangle(cornerRadius: 4))
        }
        Spacer(minLength: 0)
      }.padding(4).frame(width: width, height: height)
        .background(
          today ? Color("F0FAF6") : current ? .white : Color("F6F8F7"),
          in: RoundedRectangle(cornerRadius: 8)
        )
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(today ? green : line))
        .contentShape(Rectangle())
    }.help(tooltip.isEmpty ? "查看" + fmt(date, "M月d日") : tooltip)
  }
}
