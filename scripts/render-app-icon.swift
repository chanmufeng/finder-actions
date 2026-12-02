import AppKit

// Renders the Finder Actions app icon into the asset catalog. Run from the
// repository root with `make app-icon`.

let fileManager = FileManager.default
let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
let assets = repoRoot.appendingPathComponent("FinderActions/Assets.xcassets")
let appIconSet = assets.appendingPathComponent("AppIcon.appiconset")

try! fileManager.createDirectory(at: appIconSet, withIntermediateDirectories: true)

func render(px: Int) -> Data {
    let scale = CGFloat(px) / 1024.0
    let canvas = CGFloat(px)

    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let inset = 100 * scale
    let rect = NSRect(
        x: inset,
        y: inset,
        width: canvas - 2 * inset,
        height: canvas - 2 * inset
    )
    let corner = 185 * scale
    let squircle = NSBezierPath(roundedRect: rect, xRadius: corner, yRadius: corner)

    let background = NSGradient(colors: [
        NSColor(srgbRed: 0.13, green: 0.53, blue: 1.00, alpha: 1),
        NSColor(srgbRed: 0.35, green: 0.23, blue: 0.92, alpha: 1)
    ])!

    // Shadows are dropped at tiny sizes, where they only muddy the pixels.
    if px > 64 {
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.30)
        shadow.shadowBlurRadius = 40 * scale
        shadow.shadowOffset = NSSize(width: 0, height: -16 * scale)
        shadow.set()
        background.draw(in: squircle, angle: -90)
        NSGraphicsContext.restoreGraphicsState()
    } else {
        background.draw(in: squircle, angle: -90)
    }

    NSGraphicsContext.saveGraphicsState()
    squircle.addClip()
    let highlight = NSGradient(colors: [
        NSColor.white.withAlphaComponent(0.28),
        NSColor.white.withAlphaComponent(0.00)
    ])!
    highlight.draw(
        in: NSRect(
            x: inset,
            y: canvas / 2,
            width: canvas - 2 * inset,
            height: canvas / 2 - inset + 30 * scale
        ),
        angle: -90
    )
    NSGraphicsContext.restoreGraphicsState()

    func fillRounded(_ rect: NSRect, _ radius: CGFloat, _ color: NSColor) {
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        color.setFill()
        path.fill()
    }

    // At tiny sizes the folder turns into a white blob, so use a single
    // oversized bolt instead.
    let compact = px <= 64

    if !compact {
        let back = NSRect(
            x: 306 * scale,
            y: 520 * scale,
            width: 252 * scale,
            height: 230 * scale
        )
        fillRounded(back, 44 * scale, NSColor.white.withAlphaComponent(0.74))

        let front = NSRect(
            x: 276 * scale,
            y: 396 * scale,
            width: 472 * scale,
            height: 300 * scale
        )
        if px > 64 {
            NSGraphicsContext.saveGraphicsState()
            let frontShadow = NSShadow()
            frontShadow.shadowColor = NSColor.black.withAlphaComponent(0.20)
            frontShadow.shadowBlurRadius = 26 * scale
            frontShadow.shadowOffset = NSSize(width: 0, height: -12 * scale)
            frontShadow.set()
            fillRounded(front, 56 * scale, .white)
            NSGraphicsContext.restoreGraphicsState()
        } else {
            fillRounded(front, 56 * scale, .white)
        }
    }

    let boltWidth = (compact ? 400 : 150) * scale
    let boltHeight = (compact ? 540 : 205) * scale
    let boltX = canvas / 2 - boltWidth / 2
    let boltY = (compact ? 242 : 458) * scale

    func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
        NSPoint(x: boltX + x * boltWidth, y: boltY + y * boltHeight)
    }

    let bolt = NSBezierPath()
    bolt.move(to: point(0.62, 1.00))
    bolt.line(to: point(0.10, 0.46))
    bolt.line(to: point(0.44, 0.46))
    bolt.line(to: point(0.34, 0.00))
    bolt.line(to: point(0.90, 0.56))
    bolt.line(to: point(0.54, 0.56))
    bolt.close()

    let boltColor = NSColor(srgbRed: 1.00, green: 0.77, blue: 0.15, alpha: 1)
    if px > 64 {
        NSGraphicsContext.saveGraphicsState()
        let boltShadow = NSShadow()
        boltShadow.shadowColor = NSColor(
            calibratedRed: 0.45, green: 0.28, blue: 0.0, alpha: 0.35
        )
        boltShadow.shadowBlurRadius = 16 * scale
        boltShadow.shadowOffset = NSSize(width: 0, height: -6 * scale)
        boltShadow.set()
        boltColor.setFill()
        bolt.fill()
        NSGraphicsContext.restoreGraphicsState()
    } else {
        boltColor.setFill()
        bolt.fill()
    }

    NSGraphicsContext.saveGraphicsState()
    let border = NSBezierPath(
        roundedRect: rect.insetBy(dx: 2 * scale, dy: 2 * scale),
        xRadius: corner,
        yRadius: corner
    )
    border.lineWidth = max(1, 4 * scale)
    NSColor.white.withAlphaComponent(0.14).setStroke()
    border.stroke()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let files: [(name: String, size: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for file in files {
    try! render(px: file.size).write(
        to: appIconSet.appendingPathComponent(file.name)
    )
}

let contents = """
{
  "images" : [
    { "filename" : "icon_16x16.png", "idiom" : "mac", "scale" : "1x", "size" : "16x16" },
    { "filename" : "icon_16x16@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "16x16" },
    { "filename" : "icon_32x32.png", "idiom" : "mac", "scale" : "1x", "size" : "32x32" },
    { "filename" : "icon_32x32@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "32x32" },
    { "filename" : "icon_128x128.png", "idiom" : "mac", "scale" : "1x", "size" : "128x128" },
    { "filename" : "icon_128x128@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "128x128" },
    { "filename" : "icon_256x256.png", "idiom" : "mac", "scale" : "1x", "size" : "256x256" },
    { "filename" : "icon_256x256@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "256x256" },
    { "filename" : "icon_512x512.png", "idiom" : "mac", "scale" : "1x", "size" : "512x512" },
    { "filename" : "icon_512x512@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "512x512" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
"""
try! contents.write(
    to: appIconSet.appendingPathComponent("Contents.json"),
    atomically: true,
    encoding: .utf8
)

let assetsContents = """
{ "info" : { "author" : "xcode", "version" : 1 } }
"""
try! assetsContents.write(
    to: assets.appendingPathComponent("Contents.json"),
    atomically: true,
    encoding: .utf8
)

print("Rendered app icons to \(appIconSet.path)")
