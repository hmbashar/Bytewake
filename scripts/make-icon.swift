// Generates Resources/AppIcon.icns. Run: swift scripts/make-icon.swift
import AppKit

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px)
    let rect = NSRect(x: s * 0.06, y: s * 0.06, width: s * 0.88, height: s * 0.88)
    let bg = NSBezierPath(roundedRect: rect, xRadius: s * 0.2, yRadius: s * 0.2)
    NSGradient(colors: [NSColor(red: 0.06, green: 0.07, blue: 0.14, alpha: 1), NSColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 1)])!
        .draw(in: bg, angle: -90)
    NSGraphicsContext.current?.saveGraphicsState()
    bg.addClip()
    NSGradient(colors: [NSColor(red: 0.55, green: 0.4, blue: 1, alpha: 0.55), .clear])!
        .draw(fromCenter: NSPoint(x: s * 0.2, y: s * 0.85), radius: 0, toCenter: NSPoint(x: s * 0.2, y: s * 0.85), radius: s * 0.6, options: [])
    NSGradient(colors: [NSColor(red: 1, green: 0.3, blue: 0.55, alpha: 0.4), .clear])!
        .draw(fromCenter: NSPoint(x: s * 0.85, y: s * 0.15), radius: 0, toCenter: NSPoint(x: s * 0.85, y: s * 0.15), radius: s * 0.6, options: [])
    NSGraphicsContext.current?.restoreGraphicsState()

    // Wave line
    let wave = NSBezierPath()
    wave.lineWidth = s * 0.055
    wave.lineCapStyle = .round
    wave.lineJoinStyle = .round
    let pts: [(CGFloat, CGFloat)] = [(0.2, 0.5), (0.34, 0.5), (0.42, 0.72), (0.52, 0.3), (0.6, 0.62), (0.66, 0.5), (0.8, 0.5)]
    wave.move(to: NSPoint(x: s * pts[0].0, y: s * pts[0].1))
    for p in pts.dropFirst() { wave.line(to: NSPoint(x: s * p.0, y: s * p.1)) }
    NSGraphicsContext.current?.saveGraphicsState()
    let shadow = NSShadow(); shadow.shadowColor = NSColor(red: 0.2, green: 0.9, blue: 0.95, alpha: 0.8)
    shadow.shadowBlurRadius = s * 0.04; shadow.set()
    NSColor(red: 0.3, green: 0.93, blue: 0.95, alpha: 1).setStroke()
    wave.stroke()
    NSGraphicsContext.current?.restoreGraphicsState()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
let dir = "build/AppIcon.iconset"
try? fm.removeItem(atPath: dir)
try fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256),
                   ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
    try render(px).write(to: URL(fileURLWithPath: "\(dir)/icon_\(name).png"))
}
