import AppKit
import CoreGraphics

// macOS app icon: 1024 canvas, 824 body (Apple's grid), soft drop shadow,
// light gradient plate with a 2×2 grid of colorful rounded tiles.
let size: CGFloat = 1024
let body: CGFloat = 824
let origin = (size - body) / 2
let out = CommandLine.arguments[1]

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
                    bytesPerRow: 0, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [r / 255, g / 255, b / 255, a])!
}

func squircle(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func fillGradient(_ path: CGPath, top: CGColor, bottom: CGColor, in rect: CGRect) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let g = CGGradient(colorsSpace: cs, colors: [top, bottom] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(g, start: CGPoint(x: rect.midX, y: rect.maxY),
                           end: CGPoint(x: rect.midX, y: rect.minY), options: [])
    ctx.restoreGState()
}

// Plate with shadow.
let plateRect = CGRect(x: origin, y: origin, width: body, height: body)
let plate = squircle(plateRect, radius: body * 0.225)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0, 0, 0, 0.30))
ctx.addPath(plate)
ctx.setFillColor(rgb(255, 255, 255))
ctx.fillPath()
ctx.restoreGState()
fillGradient(plate, top: rgb(255, 255, 255), bottom: rgb(228, 231, 238), in: plateRect)

// Hairline edge for definition on light backgrounds.
ctx.saveGState()
ctx.addPath(squircle(plateRect.insetBy(dx: 1, dy: 1), radius: body * 0.225 - 1))
ctx.setStrokeColor(rgb(0, 0, 0, 0.08))
ctx.setLineWidth(2)
ctx.strokePath()
ctx.restoreGState()

// 2×2 tiles.
let pad: CGFloat = 150          // plate edge → tiles
let gap: CGFloat = 56           // between tiles
let tile = (body - pad * 2 - gap) / 2
let tileRadius = tile * 0.28
let colors: [(CGColor, CGColor)] = [
    (rgb(255, 106, 92), rgb(235, 59, 74)),    // top-left: red
    (rgb(90, 170, 255), rgb(40, 110, 240)),   // top-right: blue
    (rgb(84, 214, 120), rgb(40, 180, 90)),    // bottom-left: green
    (rgb(255, 204, 64), rgb(255, 159, 10)),   // bottom-right: yellow duck
]
for (i, c) in colors.enumerated() {
    let col = CGFloat(i % 2), row = CGFloat(i / 2)
    let rect = CGRect(x: origin + pad + col * (tile + gap),
                      y: origin + body - pad - tile - row * (tile + gap),
                      width: tile, height: tile)
    if i == 3 { drawDuck(in: rect, top: c.0, bottom: c.1); continue }
    let path = squircle(rect, radius: tileRadius)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: rgb(0, 0, 0, 0.22))
    ctx.addPath(path)
    ctx.setFillColor(c.1)
    ctx.fillPath()
    ctx.restoreGState()
    fillGradient(path, top: c.0, bottom: c.1, in: rect)
    // Subtle top highlight.
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let hl = CGGradient(colorsSpace: cs, colors: [rgb(255, 255, 255, 0.35), rgb(255, 255, 255, 0)] as CFArray,
                        locations: [0, 1])!
    ctx.drawLinearGradient(hl, start: CGPoint(x: rect.midX, y: rect.maxY),
                           end: CGPoint(x: rect.midX, y: rect.midY), options: [])
    ctx.restoreGState()
}

// Side-view outline duck, facing left, filling `rect`.
func drawDuck(in rect: CGRect, top: CGColor, bottom: CGColor) {
    let u = rect.width / 100   // design on a 100×100 grid, y up
    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * u, y: rect.minY + y * u) }

    // Body: rounded bottom, tail flicking up at the right.
    let bodyPath = CGMutablePath()
    bodyPath.move(to: p(30, 52))
    bodyPath.addCurve(to: p(8, 34), control1: p(16, 52), control2: p(8, 45))
    bodyPath.addCurve(to: p(40, 10), control1: p(8, 18), control2: p(22, 10))
    bodyPath.addLine(to: p(66, 10))
    bodyPath.addCurve(to: p(94, 36), control1: p(84, 10), control2: p(94, 20))
    bodyPath.addCurve(to: p(90, 58), control1: p(94, 46), control2: p(93, 54))
    bodyPath.addCurve(to: p(72, 46), control1: p(86, 52), control2: p(80, 46))
    bodyPath.addLine(to: p(56, 46))
    bodyPath.closeSubpath()

    // Head.
    let head = CGPath(ellipseIn: CGRect(origin: p(18, 44), size: CGSize(width: 40 * u, height: 40 * u)), transform: nil)
    let outline = bodyPath.union(head)

    // Beak, pointing left.
    let beak = CGMutablePath()
    beak.move(to: p(22, 70))
    beak.addCurve(to: p(4, 62), control1: p(12, 71), control2: p(4, 67))
    beak.addCurve(to: p(22, 58), control1: p(8, 58), control2: p(16, 57))
    beak.closeSubpath()

    // Solid silhouette: body + head + beak as one shape, filled with the tile gradient.
    let silhouette = outline.union(beak)
    // Light shadow only: a heavy one blurs the silhouette at small sizes.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: rgb(0, 0, 0, 0.12))
    ctx.addPath(silhouette)
    ctx.setFillColor(bottom)
    ctx.fillPath()
    ctx.restoreGState()
    fillGradient(silhouette, top: top, bottom: bottom, in: rect)
    ctx.restoreGState()
}

let image = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: image)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote", out)
