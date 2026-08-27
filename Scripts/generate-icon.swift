// Generates the ColorGrab app icon set (all PNG sizes + Contents.json) using CoreGraphics.
//
//   swift Scripts/generate-icon.swift [path/to/AppIcon.appiconset]
//
// Tweak the colors/shapes below and re-run (or `make icon`) to regenerate.

import AppKit
import UniformTypeIdentifiers

let outputDir = URL(fileURLWithPath: CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "ColorGrab/Assets.xcassets/AppIcon.appiconset")

let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: srgb, components: [
        CGFloat((hex >> 16) & 0xFF) / 255,
        CGFloat((hex >> 8) & 0xFF) / 255,
        CGFloat(hex & 0xFF) / 255,
        alpha,
    ])!
}

// MARK: - Drawing (1024×1024 coordinate space, origin bottom-left)

/// `scale` is pixels-per-point of the target bitmap; shadows are specified in device space so they need it.
func drawIcon(in ctx: CGContext, scale: CGFloat) {
    // Background plate: the standard macOS rounded square (824pt on a 1024pt canvas).
    let plate = CGRect(x: 100, y: 100, width: 824, height: 824)
    let platePath = CGPath(roundedRect: plate, cornerWidth: 185, cornerHeight: 185, transform: nil)

    ctx.saveGState()
    ctx.addPath(platePath)
    ctx.clip()
    let gradient = CGGradient(
        colorsSpace: srgb,
        colors: [rgb(0x7C5CFF), rgb(0xFF5E8E), rgb(0xFFB047)] as CFArray,
        locations: [0, 0.52, 1]
    )!
    ctx.drawLinearGradient(
        gradient,
        start: CGPoint(x: plate.minX, y: plate.maxY),
        end: CGPoint(x: plate.maxX, y: plate.minY),
        options: []
    )
    // Soft highlight along the top edge for a little depth.
    let glow = CGGradient(
        colorsSpace: srgb,
        colors: [rgb(0xFFFFFF, alpha: 0.22), rgb(0xFFFFFF, alpha: 0)] as CFArray,
        locations: [0, 1]
    )!
    let glowCenter = CGPoint(x: 512, y: 990)
    ctx.drawRadialGradient(glow, startCenter: glowCenter, startRadius: 0, endCenter: glowCenter, endRadius: 720, options: [])
    ctx.restoreGState()

    // Eyedropper + droplet, composited together so the drop shadow follows their combined silhouette.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -14 * scale), blur: 36 * scale, color: rgb(0x000000, alpha: 0.30))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)

    let sampled = rgb(0x2EE6C8)   // the "picked" color shown in the tube and the droplet

    // The dropper is drawn pointing straight up in local coordinates, then rotated 45° so the tip points bottom-left.
    ctx.saveGState()
    ctx.translateBy(x: 548, y: 548)
    ctx.rotate(by: -.pi / 4)

    ctx.setFillColor(rgb(0xFFFFFF))
    ctx.setStrokeColor(rgb(0xFFFFFF))
    ctx.setLineJoin(.round)
    ctx.setLineCap(.round)

    // Rubber bulb
    ctx.addPath(CGPath(roundedRect: CGRect(x: -92, y: 120, width: 184, height: 200), cornerWidth: 72, cornerHeight: 72, transform: nil))
    ctx.fillPath()
    // Collar
    ctx.addPath(CGPath(roundedRect: CGRect(x: -128, y: 74, width: 256, height: 62), cornerWidth: 20, cornerHeight: 20, transform: nil))
    ctx.fillPath()
    // Glass tube tapering to the tip (filled + stroked with round joins for soft corners)
    let tube = CGMutablePath()
    tube.move(to: CGPoint(x: -60, y: 80))
    tube.addLine(to: CGPoint(x: 60, y: 80))
    tube.addLine(to: CGPoint(x: 24, y: -250))
    tube.addLine(to: CGPoint(x: 7, y: -330))
    tube.addLine(to: CGPoint(x: -7, y: -330))
    tube.addLine(to: CGPoint(x: -24, y: -250))
    tube.closeSubpath()
    ctx.addPath(tube)
    ctx.fillPath()
    ctx.setLineWidth(14)
    ctx.addPath(tube)
    ctx.strokePath()

    // Sampled color sitting in the lower part of the tube
    let liquid = CGMutablePath()
    liquid.move(to: CGPoint(x: -27, y: -110))
    liquid.addLine(to: CGPoint(x: 27, y: -110))
    liquid.addLine(to: CGPoint(x: 12, y: -250))
    liquid.addLine(to: CGPoint(x: 3, y: -306))
    liquid.addLine(to: CGPoint(x: -3, y: -306))
    liquid.addLine(to: CGPoint(x: -12, y: -250))
    liquid.closeSubpath()
    ctx.setFillColor(sampled)
    ctx.addPath(liquid)
    ctx.fillPath()
    ctx.restoreGState()

    // Droplet falling from the tip (tip is at ≈ (315, 315) after rotation).
    let dropCenter = CGPoint(x: 315, y: 214)
    let dropRadius: CGFloat = 34
    let apexDistance = dropRadius * 1.85
    let tangent = acos(dropRadius / apexDistance)
    let drop = CGMutablePath()
    drop.move(to: CGPoint(x: dropCenter.x, y: dropCenter.y + apexDistance))
    drop.addLine(to: CGPoint(x: dropCenter.x + dropRadius * cos(.pi / 2 - tangent), y: dropCenter.y + dropRadius * sin(.pi / 2 - tangent)))
    drop.addArc(center: dropCenter, radius: dropRadius, startAngle: .pi / 2 - tangent, endAngle: .pi / 2 + tangent, clockwise: true)
    drop.closeSubpath()
    ctx.setFillColor(sampled)
    ctx.addPath(drop)
    ctx.fillPath()

    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

// MARK: - Rendering

func render(pixels: Int) -> CGImage {
    let ctx = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
        space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    let scale = CGFloat(pixels) / 1024
    ctx.scaleBy(x: scale, y: scale)
    drawIcon(in: ctx, scale: scale)
    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) throws {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "generate-icon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Can't create \(url.path)"])
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        throw NSError(domain: "generate-icon", code: 2, userInfo: [NSLocalizedDescriptionKey: "Can't write \(url.path)"])
    }
}

// MARK: - Asset catalog output

let slots: [(size: Int, scale: Int)] = [
    (16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2),
]

do {
    try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)
    var images: [[String: String]] = []
    for slot in slots {
        let filename = "icon_\(slot.size)x\(slot.size)\(slot.scale == 2 ? "@2x" : "").png"
        try writePNG(render(pixels: slot.size * slot.scale), to: outputDir.appendingPathComponent(filename))
        images.append(["filename": filename, "idiom": "mac", "scale": "\(slot.scale)x", "size": "\(slot.size)x\(slot.size)"])
        print("wrote \(filename)")
    }
    let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
    let data = try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    try data.write(to: outputDir.appendingPathComponent("Contents.json"))
    print("wrote Contents.json")
} catch {
    FileHandle.standardError.write("error: \(error.localizedDescription)\n".data(using: .utf8)!)
    exit(1)
}
