// Draws the DMG window background: scripts/dmg/background.png (660x400) and background@2x.png.
// Run it only when the design changes; make-dmg.sh uses the committed PNGs.
// Layout matches make-dmg.sh: MouseTrap.app at (170, 190), Applications at (490, 190), icons 128 pt.
// Usage: swift scripts/dmg/background.swift
import AppKit

let dir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
let W: CGFloat = 660, H: CGFloat = 400

func draw(scale: CGFloat, to name: String) {
    let w = Int(W * scale), h = Int(H * scale)
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: scale, y: scale)
    // CG origin is bottom-left; layout numbers are top-left, so flip y.
    let fy = { (y: CGFloat) in H - y }

    let grad = CGGradient(colorsSpace: cs, colors: [
        CGColor(srgbRed: 0.15, green: 0.15, blue: 0.16, alpha: 1),
        CGColor(srgbRed: 0.10, green: 0.10, blue: 0.11, alpha: 1),
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: 0), options: [])

    // Arrow from the app to Applications, in the app's yellow.
    let yellow = CGColor(srgbRed: 1.0, green: 0.86, blue: 0.0, alpha: 1)
    let y = fy(190), x0: CGFloat = 262, x1: CGFloat = 398
    ctx.setStrokeColor(yellow); ctx.setLineWidth(5); ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: x0, y: y)); ctx.addLine(to: CGPoint(x: x1 - 12, y: y)); ctx.strokePath()
    ctx.setFillColor(yellow)
    ctx.move(to: CGPoint(x: x1, y: y)); ctx.addLine(to: CGPoint(x: x1 - 18, y: y + 12))
    ctx.addLine(to: CGPoint(x: x1 - 18, y: y - 12)); ctx.closePath(); ctx.fillPath()

    // Caption.
    let ns = NSGraphicsContext(cgContext: ctx, flipped: false)
    NSGraphicsContext.current = ns
    let text = "Drag MouseTrap to Applications" as NSString
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 16, weight: .semibold),
        .foregroundColor: NSColor(srgbRed: 0.85, green: 0.85, blue: 0.88, alpha: 1),
    ]
    let size = text.size(withAttributes: attrs)
    text.draw(at: NSPoint(x: (W - size.width) / 2, y: fy(318) - size.height), withAttributes: attrs)
    NSGraphicsContext.current = nil

    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(name))
}

draw(scale: 1, to: "background.png")
draw(scale: 2, to: "background@2x.png")
print("wrote", dir.path)
