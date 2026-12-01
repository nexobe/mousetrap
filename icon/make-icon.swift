// Draws the MouseTrap app icon as a 1024x1024 PNG.
// Usage: swift icon/make-icon.swift <output.png>
import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"

let yellow = CGColor(srgbRed: 1.0, green: 0.86, blue: 0.0, alpha: 1)
let black = CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)
let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

// macOS icon grid: 824pt tile centered on a 1024 canvas.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

// Soft shadow under the tile.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: CGColor(gray: 0, alpha: 0.35))
ctx.addPath(tilePath)
ctx.setFillColor(black)
ctx.fillPath()
ctx.restoreGState()

// Tile background: dark gradient.
ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()
let grad = CGGradient(colorsSpace: cs, colors: [
    CGColor(srgbRed: 0.16, green: 0.17, blue: 0.22, alpha: 1),
    CGColor(srgbRed: 0.04, green: 0.04, blue: 0.06, alpha: 1),
] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

let c = CGPoint(x: 512, y: 512)
let ringR: CGFloat = 210
let gap = ringR + 50

// Crosshair lines, from the tile edge to just outside the ring.
let cross = CGMutablePath()
cross.move(to: CGPoint(x: tile.minX, y: c.y)); cross.addLine(to: CGPoint(x: c.x - gap, y: c.y))
cross.move(to: CGPoint(x: c.x + gap, y: c.y)); cross.addLine(to: CGPoint(x: tile.maxX, y: c.y))
cross.move(to: CGPoint(x: c.x, y: tile.minY)); cross.addLine(to: CGPoint(x: c.x, y: c.y - gap))
cross.move(to: CGPoint(x: c.x, y: c.y + gap)); cross.addLine(to: CGPoint(x: c.x, y: tile.maxY))
ctx.setLineCap(.round)
ctx.addPath(cross); ctx.setStrokeColor(black); ctx.setLineWidth(46); ctx.strokePath()
ctx.addPath(cross); ctx.setStrokeColor(yellow); ctx.setLineWidth(26); ctx.strokePath()

// Ring.
let ring = CGPath(ellipseIn: CGRect(x: c.x - ringR, y: c.y - ringR, width: ringR * 2, height: ringR * 2), transform: nil)
ctx.addPath(ring); ctx.setStrokeColor(black); ctx.setLineWidth(84); ctx.strokePath()
ctx.addPath(ring); ctx.setStrokeColor(yellow); ctx.setLineWidth(58); ctx.strokePath()

// Pointer arrow, tip at the center of the ring.
let s: CGFloat = 13
let pts: [(CGFloat, CGFloat)] = [(0, 0), (0, -17), (4, -13), (7, -20), (10, -18.6), (7, -12), (12, -12)]
let arrow = CGMutablePath()
let tip = CGPoint(x: c.x - 40, y: c.y + 110)
for (i, p) in pts.enumerated() {
    let q = CGPoint(x: tip.x + p.0 * s, y: tip.y + p.1 * s)
    i == 0 ? arrow.move(to: q) : arrow.addLine(to: q)
}
arrow.closeSubpath()
ctx.setLineJoin(.round)
ctx.addPath(arrow); ctx.setStrokeColor(black); ctx.setLineWidth(30); ctx.strokePath()
ctx.addPath(arrow); ctx.setStrokeColor(white); ctx.setLineWidth(14); ctx.strokePath()
ctx.addPath(arrow); ctx.setFillColor(black); ctx.fillPath()
ctx.restoreGState()

let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
