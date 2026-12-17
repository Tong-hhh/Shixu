import AppKit

let img = NSImage(size: NSSize(width: 1024, height: 1024))
img.lockFocus()
let bg = NSBezierPath(
  roundedRect: NSRect(x: 84, y: 84, width: 856, height: 856), xRadius: 198, yRadius: 198)
NSGradient(
  starting: NSColor(red: 0.22, green: 0.75, blue: 0.6, alpha: 1),
  ending: NSColor(red: 0.01, green: 0.34, blue: 0.31, alpha: 1))!.draw(in: bg, angle: -65)
NSColor.white.setStroke()
let p = NSBezierPath()
p.lineWidth = 70
p.lineCapStyle = .round
p.lineJoinStyle = .round
p.appendArc(withCenter: NSPoint(x: 512, y: 512), radius: 284, startAngle: 57, endAngle: 382)
p.stroke()
let c = NSBezierPath()
c.lineWidth = 74
c.lineCapStyle = .round
c.lineJoinStyle = .round
c.move(to: NSPoint(x: 365, y: 516))
c.line(to: NSPoint(x: 485, y: 399))
c.line(to: NSPoint(x: 800, y: 734))
c.stroke()
img.unlockFocus()
try NSBitmapImageRep(data: img.tiffRepresentation!)!.representation(using: .png, properties: [:])!
  .write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
