import SwiftUI

struct SnapshotsView: View {
  @ObservedObject var store: Store
  let onRestore: () -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var selected: Snapshot?
  @State private var preview: Board?
  @State private var confirmRestore = false
  @State private var confirmDelete = false
  @State private var failure = ""

  private func select(_ item: Snapshot?) {
    selected = item
    preview = nil
    failure = ""
    do { preview = try item?.read() }
    catch { failure = "无法读取快照，" + error.localizedDescription }
  }

  private func manualBackup() {
    do {
      let item = try store.archive.write(store.data, kind: .manual)
      store.reloadSnapshots()
      select(item)
    } catch { failure = "备份失败，" + error.localizedDescription }
  }

  private var sidebar: some View {
    ScrollView {
      LazyVStack(spacing: 4) {
        ForEach(store.snapshots) { item in
          Button { select(item) } label: {
            VStack(alignment: .leading, spacing: 5) {
              Text(item.timestamp).monospacedDigit().fontWeight(.medium)
              Text(item.kind.label).font(.caption).foregroundStyle(green)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(10)
              .background(item == selected ? Color("D9EEE7") : .clear, in: RoundedRectangle(cornerRadius: 8))
              .contentShape(Rectangle())
          }.buttonStyle(.plain)
        }
      }
    }.frame(width: 188)
  }

  private func contents(_ board: Board) -> some View {
    let entries = board.jobs.flatMap(\.entries).sorted { $0.sortDate < $1.sortDate }
    return ScrollView {
      LazyVStack(alignment: .leading, spacing: 10) {
        Text("\(board.projects.count) 个项目 · \(board.jobs.count) 个任务").font(.headline)
        ForEach(entries) { entry in
          let project = board.projects.first { $0.id == entry.job.project }
          VStack(alignment: .leading, spacing: 4) {
            Text(entry.start.map { date in
              fmt(date, "yyyy-MM-dd EEE ") + (entry.period?.label ?? fmt(date, "HH:mm"))
            } ?? "未排期").foregroundStyle(green)
            Text([project?.name, entry.job.name].compactMap { $0 }.joined(separator: " · "))
              .strikethrough(entry.job.done)
          }
          Divider()
        }
        if !board.projects.isEmpty {
          Text("项目").font(.headline)
          ForEach(board.projects) { p in
            Text(p.name + (p.longTerm.map { " · " + ($0.month?.label ?? "长期项目") } ?? ""))
          }
        }
      }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 8)
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Label("备份快照", systemImage: "externaldrive").font(.title2.bold())
        Spacer()
        Button("关闭") { dismiss() }.keyboardShortcut(.cancelAction)
      }
      HStack {
        Picker("自动备份", selection: $store.frequency) {
          ForEach(BackupFrequency.allCases, id: \.self) { option in
            Text(option.label).tag(option)
          }
        }.fixedSize()
        Spacer()
        Button("立即备份", action: manualBackup).disabled(store.locked)
      }
      Text("时序运行时按所选频率检查变更。本机保留最近 \(SnapshotArchive.limit) 份自动快照，手动和恢复前快照需自行删除。")
        .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      Divider()
      if store.snapshots.isEmpty {
        ContentUnavailableView("暂无快照", systemImage: "externaldrive",
          description: Text("点击「立即备份」保存当前任务和项目。"))
      } else {
        HStack(spacing: 12) {
          sidebar
          Divider()
          if let preview {
            contents(preview).id(selected?.id)
          } else {
            ContentUnavailableView("请选择可用的快照", systemImage: "doc")
          }
        }
      }
      if !failure.isEmpty || !store.backupError.isEmpty {
        Text(failure.isEmpty ? store.backupError : failure).foregroundStyle(.red)
      }
      Divider()
      HStack {
        Button("删除快照", role: .destructive) { confirmDelete = true }.disabled(selected == nil)
        Spacer()
        Button("恢复此快照") { confirmRestore = true }
          .buttonStyle(.borderedProminent).disabled(preview == nil || store.locked)
      }
    }.padding(24).frame(width: 700, height: 540)
      .onAppear {
        store.reloadSnapshots()
        select(store.snapshots.first)
      }
      .onChange(of: store.snapshots) { _, items in
        if !items.contains(where: { $0 == selected }) {
          confirmRestore = false
          confirmDelete = false
          select(items.first)
        }
      }
      .alert("恢复 \(selected?.timestamp ?? "") 的快照？", isPresented: $confirmRestore) {
        Button("取消", role: .cancel) {}
        Button("恢复", role: .destructive) {
          if let selected, store.restore(selected) {
            onRestore()
            dismiss()
          }
        }
      } message: {
        Text("将先备份当前数据，再替换全部任务、备注和项目，并重新安排提醒。操作日志会保留。")
      }
      .alert("删除 \(selected?.timestamp ?? "") 的快照？", isPresented: $confirmDelete) {
        Button("取消", role: .cancel) {}
        Button("删除", role: .destructive) {
          guard let item = selected else { return }
          do {
            try FileManager.default.removeItem(at: item.url)
            store.reloadSnapshots()
            select(store.snapshots.first)
          } catch { failure = error.localizedDescription }
        }
      } message: { Text("删除后无法恢复这份快照，当前日程不受影响。") }
  }
}
