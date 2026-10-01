import AppKit
let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()
NSColor(calibratedRed: 0.75, green: 0.08, blue: 0.19, alpha: 1).setFill()
NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
let gradient = NSGradient(starting: NSColor(calibratedRed: 0.88, green: 0.18, blue: 0.28, alpha: 1), ending: NSColor(calibratedRed: 0.64, green: 0.03, blue: 0.13, alpha: 1))!
gradient.draw(in: NSBezierPath(rect: NSRect(origin: .zero, size: size)), angle: -65)
// An original paired-pin mark: two cards, one calm saved idea.
NSColor.white.withAlphaComponent(0.22).setFill()
NSBezierPath(roundedRect: NSRect(x: 234, y: 260, width: 490, height: 570), xRadius: 100, yRadius: 100).fill()
NSColor.white.setFill()
let mark = NSBezierPath()
mark.move(to: NSPoint(x: 380, y: 210)); mark.line(to: NSPoint(x: 380, y: 715))
mark.curve(to: NSPoint(x: 465, y: 800), controlPoint1: NSPoint(x: 380, y: 762), controlPoint2: NSPoint(x: 418, y: 800))
mark.line(to: NSPoint(x: 650, y: 800)); mark.curve(to: NSPoint(x: 735, y: 715), controlPoint1: NSPoint(x: 697, y: 800), controlPoint2: NSPoint(x: 735, y: 762))
mark.line(to: NSPoint(x: 735, y: 210)); mark.line(to: NSPoint(x: 558, y: 332)); mark.close(); mark.fill()
NSColor(calibratedRed: 0.77, green: 0.08, blue: 0.19, alpha: 1).setFill()
NSBezierPath(ovalIn: NSRect(x: 510, y: 615, width: 96, height: 96)).fill()
image.unlockFocus()
let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
