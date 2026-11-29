// Draws the Gooseneck app icon at every size the AppIcon set needs.
// Usage: swift scripts/make-icon.swift <outdir>
// Each size is drawn fresh at that size (not downscaled), so small sizes stay sharp.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let sizes = [16, 32, 64, 128, 256, 512, 1024]

func hex(_ value: UInt32, alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: alpha)
}

// Design coordinates are on a 1024 canvas with the origin at top-left.
// The context is scaled per size and flipped so drawing code can use those coordinates directly.
func drawIcon(pixels: Int) {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 32) else {
        fatalError("could not create bitmap for \(pixels)px")
    }
    guard let context = NSGraphicsContext(bitmapImageRep: rep) else {
        fatalError("could not create context for \(pixels)px")
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.cgContext.clear(CGRect(x: 0, y: 0, width: pixels, height: pixels))

    let s = CGFloat(pixels) / 1024
    let transform = NSAffineTransform()
    transform.translateX(by: 0, yBy: CGFloat(pixels))
    transform.scaleX(by: s, yBy: -s)
    transform.concat()

    // Tile with vertical gradient, top to bottom.
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                            xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    tile.addClip()
    let gradient = NSGradient(starting: hex(0x3DDC84), ending: hex(0x0F7A4C))!
    gradient.draw(from: NSPoint(x: 0, y: 100), to: NSPoint(x: 0, y: 924),
                  options: [.drawsBeforeStartingLocation, .drawsAfterEndingLocation])
    NSGraphicsContext.restoreGraphicsState()

    // Speech bubble with tail at bottom-left.
    let white = hex(0xFFFFFF)
    white.setFill()
    NSBezierPath(roundedRect: NSRect(x: 210, y: 250, width: 604, height: 440),
                 xRadius: 140, yRadius: 140).fill()
    let tail = NSBezierPath()
    tail.move(to: NSPoint(x: 300, y: 670))
    tail.line(to: NSPoint(x: 250, y: 800))
    tail.line(to: NSPoint(x: 420, y: 680))
    tail.close()
    tail.fill()

    // Goose neck: S-curve from the body up to the head.
    let ink = hex(0x1E2B2F)
    ink.setStroke()
    ink.setFill()
    let neck = NSBezierPath()
    neck.move(to: NSPoint(x: 420, y: 640))
    neck.curve(to: NSPoint(x: 520, y: 360),
               controlPoint1: NSPoint(x: 360, y: 520),
               controlPoint2: NSPoint(x: 560, y: 470))
    neck.lineWidth = 58
    neck.lineCapStyle = .round
    neck.stroke()

    // Head.
    NSBezierPath(ovalIn: NSRect(x: 548 - 62, y: 335 - 62, width: 124, height: 124)).fill()

    // Beak.
    hex(0xF5A623).setFill()
    let beak = NSBezierPath()
    beak.move(to: NSPoint(x: 600, y: 315))
    beak.line(to: NSPoint(x: 690, y: 345))
    beak.line(to: NSPoint(x: 600, y: 370))
    beak.close()
    beak.fill()

    // Eye.
    white.setFill()
    NSBezierPath(ovalIn: NSRect(x: 560 - 12, y: 320 - 12, width: 24, height: 24)).fill()

    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("could not encode \(pixels)px PNG")
    }
    let url = URL(fileURLWithPath: outDir).appendingPathComponent("icon_\(pixels).png")
    do {
        try png.write(to: url)
    } catch {
        fatalError("could not write \(url.path): \(error)")
    }
    print("wrote \(url.path)")
}

try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
for size in sizes {
    drawIcon(pixels: size)
}
