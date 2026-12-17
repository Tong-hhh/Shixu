import AppKit
import SwiftUI

@main
struct Screenshots {
  @MainActor static func main() throws {
    _ = NSApplication.shared
    NSApp.appearance = NSAppearance(named: .aqua)
    let store = Store()
    let task = store.data.jobs[4]
    try render(Home(s: store).frame(width: 1040, height: 760), "today")
    try render(
      SchedulePanel(initial: task.start ?? Date(), includeTime: true, forTask: true) { _ in }
        .background(.white), "calendar")
  }
  @MainActor static func render<V: View>(_ view: V, _ name: String) throws {
    let host = NSHostingView(
      rootView: view.tint(green).environment(\.locale, Locale(identifier: "zh_CN")))
    let window = NSWindow(
      contentRect: NSRect(origin: .zero, size: host.fittingSize), styleMask: .borderless,
      backing: .buffered, defer: false)
    window.contentView = host
    window.displayIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.35))
    host.layoutSubtreeIfNeeded()
    let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
    host.cacheDisplay(in: host.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "docs/screenshots/\(name).png"))
  }
}
