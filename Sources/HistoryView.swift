import SwiftUI

struct HistoryView: View {
  @ObservedObject var store: Store
  @Environment(\.dismiss) private var dismiss
  @State private var search = ""
  @State private var confirming = false

  private var history: [Activity] { store.data.history ?? [] }
  private var matches: [Activity] {
    let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !query.isEmpty else { return history }
    return history.filter { item in
      ([item.subject, item.action, item.timestamp] + item.details)
        .contains { $0.localizedCaseInsensitiveContains(query) }
    }
  }

  var body: some View {
    let items = matches
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Label("操作日志", systemImage: "clock.arrow.circlepath").font(.title2.bold())
        Spacer()
        Button("关闭") { dismiss() }.keyboardShortcut(.cancelAction)
      }
      TextField("搜索任务、项目、操作或日期（如 12-19）", text: $search)
        .textFieldStyle(.roundedBorder).controlSize(.large)
      Divider()
      if items.isEmpty {
        ContentUnavailableView(
          history.isEmpty ? "暂无操作记录" : "没有匹配的记录",
          systemImage: history.isEmpty ? "clock" : "magnifyingglass",
          description: Text(history.isEmpty ? "保存任务或项目的更改后，记录会显示在这里。" : "请尝试其他关键词。"))
      } else {
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(items) { item in
              VStack(alignment: .leading, spacing: 6) {
                HStack {
                  Text(item.action).fontWeight(.semibold).foregroundStyle(green)
                  Spacer()
                  Text(item.timestamp).monospacedDigit().foregroundStyle(muted)
                }
                Text(item.subject).font(.system(size: 16, weight: .medium))
                Text(item.details.joined(separator: "\n")).lineSpacing(4)
                  .foregroundStyle(.secondary)
              }.fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
              Divider()
            }
          }.padding(.trailing, 12)
        }.id(search)
      }
      HStack {
        Text("仅在本机保留最近 \(Activity.limit) 条记录").foregroundStyle(muted)
        Spacer()
        Button("清空日志", role: .destructive) { confirming = true }.disabled(history.isEmpty)
      }
    }.foregroundStyle(ink).padding(24).frame(width: 620, height: 500)
      .alert("清空全部操作日志？", isPresented: $confirming) {
        Button("取消", role: .cancel) {}
        Button("清空", role: .destructive) { store.clearHistory() }
      } message: {
        Text("所有记录将永久删除。任务和项目会保留。")
      }
  }
}
