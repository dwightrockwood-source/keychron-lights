import AppKit
let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
let rect = CGRect(x: 100, y: 100, width: 824, height: 824)
let bg = NSBezierPath(roundedRect: rect, xRadius: 185, yRadius: 185)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 30, color: NSColor.black.withAlphaComponent(0.5).cgColor)
NSGradient(colors: [NSColor(calibratedWhite: 0.16, alpha: 1), NSColor(calibratedWhite: 0.04, alpha: 1)])!.draw(in: bg, angle: -90)
ctx.restoreGState()
bg.addClip()
NSGradient(colors: [NSColor.systemTeal.withAlphaComponent(0.55), NSColor.clear])!
  .draw(fromCenter: NSPoint(x: 470, y: 480), radius: 0, toCenter: NSPoint(x: 470, y: 480), radius: 520, options: [])
// keycaps 3 cols x 3 rows on the left, knob on the right
let gap: CGFloat = 28, kw: CGFloat = 140
let ox: CGFloat = 170, oy: CGFloat = 512 - (3 * kw + 2 * gap) / 2
for r in 0..<3 { for c in 0..<3 {
  let i = r * 3 + c
  let hue = 0.45 + CGFloat(i) / 14
  let col = NSColor(calibratedHue: hue.truncatingRemainder(dividingBy: 1), saturation: 0.85, brightness: 1, alpha: 1)
  let k = CGRect(x: ox + CGFloat(c) * (kw + gap), y: oy + CGFloat(2 - r) * (kw + gap), width: kw, height: kw)
  ctx.saveGState()
  ctx.setShadow(offset: .zero, blur: 50, color: col.cgColor)
  let p = NSBezierPath(roundedRect: k, xRadius: 28, yRadius: 28)
  NSGradient(colors: [col.blended(withFraction: 0.35, of: .white)!, col])!.draw(in: p, angle: -90)
  ctx.restoreGState()
  NSColor.white.withAlphaComponent(0.18).setFill()
  NSBezierPath(roundedRect: k.insetBy(dx: 17, dy: 17).offsetBy(dx: 0, dy: 7), xRadius: 18, yRadius: 18).fill()
} }
// knob
let kc = NSPoint(x: 760, y: 512)
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 60, color: NSColor.systemPink.cgColor)
let knob = NSBezierPath(ovalIn: CGRect(x: kc.x - 95, y: kc.y - 95, width: 190, height: 190))
NSGradient(colors: [NSColor(calibratedWhite: 0.55, alpha: 1), NSColor(calibratedWhite: 0.2, alpha: 1)])!.draw(in: knob, angle: -90)
ctx.restoreGState()
let ring = NSBezierPath(ovalIn: CGRect(x: kc.x - 95, y: kc.y - 95, width: 190, height: 190)); ring.lineWidth = 14
NSColor.systemPink.setStroke(); ring.stroke()
let notch = NSBezierPath(roundedRect: CGRect(x: kc.x - 8, y: kc.y + 30, width: 16, height: 50), xRadius: 8, yRadius: 8)
NSColor.white.setFill(); notch.fill()
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
