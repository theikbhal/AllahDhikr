import AppKit
let s: CGFloat = 1024
let img = NSImage(size: NSSize(width: s, height: s))
img.lockFocus()
NSColor(red: 0.04, green: 0.30, blue: 0.22, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 40, y: 40, width: 944, height: 944), xRadius: 210, yRadius: 210).fill()
let a: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 520, weight: .bold), .foregroundColor: NSColor(red: 0.95, green: 0.8, blue: 0.35, alpha: 1)]
let t = NSAttributedString(string: "الله", attributes: a); let z = t.size()
t.draw(at: NSPoint(x: (s - z.width) / 2, y: (s - z.height) / 2))
img.unlockFocus()
let r = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
