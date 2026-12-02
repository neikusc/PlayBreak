import AppKit

// Native drawing keeps this development asset reproducible without third-party tools.
let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
NSColor(calibratedRed: 0.09, green: 0.42, blue: 0.30, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 24, y: 24, width: 976, height: 976), xRadius: 220, yRadius: 220).fill()
NSColor.white.withAlphaComponent(0.15).setStroke()
let ring = NSBezierPath(ovalIn: NSRect(x: 160, y: 160, width: 704, height: 704)); ring.lineWidth = 38; ring.stroke()
if let symbol = NSImage(systemSymbolName: "leaf.fill", accessibilityDescription: nil) {
    let config = NSImage.SymbolConfiguration(pointSize: 400, weight: .medium)
    let leaf = symbol.withSymbolConfiguration(config) ?? symbol
    let tinted = NSImage(size: leaf.size)
    tinted.lockFocus()
    leaf.draw(at: .zero, from: .zero, operation: .sourceOver, fraction: 1)
    NSColor.white.setFill()
    NSRect(origin: .zero, size: leaf.size).fill(using: .sourceAtop)
    tinted.unlockFocus()
    tinted.draw(in: NSRect(x: 282, y: 282, width: 460, height: 460))
}
image.unlockFocus()
guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff), let png = bitmap.representation(using: .png, properties: [:]) else { fatalError("Could not render app icon") }
try png.write(to: URL(fileURLWithPath: "PlayBreak/Assets.xcassets/AppIcon.appiconset/Icon.png"))
