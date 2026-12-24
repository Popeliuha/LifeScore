// Draws the App Store "Header" banner from the app icon and screenshots.
// Usage: swift scripts/draw-banner.swift <width> <height> <out.png|out.jpg>
// Run from the project root. Key content (icon, name, tagline) stays in the
// centre: App Store crops the sides on narrow screens.
import AppKit

let args = CommandLine.arguments
let W = CGFloat(Double(args[1])!), H = CGFloat(Double(args[2])!)
let outURL = URL(fileURLWithPath: args[3])

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func c(_ h: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a)
}
func image(_ path: String) -> CGImage {
    var rect = CGRect.zero
    return NSImage(contentsOfFile: path)!.cgImage(forProposedRect: &rect, context: nil, hints: nil)!
}

// Background: graphite with a green glow on the left and a red one on the right,
// the two halves of the icon's brain.
ctx.setFillColor(c(0x151517)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
for (color, x, y) in [(c(0x6BA329, 0.42), W * 0.18, H * 0.25), (c(0xD1263D, 0.38), W * 0.82, H * 0.78)] {
    let glow = CGGradient(colorsSpace: cs, colors: [color, color.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: x, y: y), startRadius: 0,
                           endCenter: CGPoint(x: x, y: y), endRadius: H * 0.95, options: [])
}

// Phones fanning out on both sides, outer ones first so inner ones overlap them.
let shots = "sources/screenshots/original/"
let pairs: [(left: String, right: String)] = [
    ("1-profile", "3-checklist"),
    ("4-year", "2-achievements"),
    ("6-weight", "8-profile-dark"),
]
let phoneH = H * 0.74
let phoneW = phoneH * 1320 / 2868
let offsets: [CGFloat] = [0.60, 0.90, 1.20]   // × H from the centre
let tilts: [CGFloat] = [5, 10, 15]            // degrees
let drops: [CGFloat] = [0.00, 0.05, 0.10]     // × H lower than centre

func drawPhone(_ name: String, centerX: CGFloat, tilt: CGFloat, drop: CGFloat) {
    let shot = image(shots + name + ".png")
    ctx.saveGState()
    ctx.translateBy(x: centerX, y: H / 2 - drop * H)
    ctx.rotate(by: tilt * .pi / 180)
    let bezel = phoneW * 0.035
    let body = CGRect(x: -phoneW / 2 - bezel, y: -phoneH / 2 - bezel, width: phoneW + 2 * bezel, height: phoneH + 2 * bezel)
    let screen = CGRect(x: -phoneW / 2, y: -phoneH / 2, width: phoneW, height: phoneH)
    ctx.setShadow(offset: CGSize(width: 0, height: -H * 0.012), blur: H * 0.05, color: c(0x000000, 0.65))
    ctx.addPath(CGPath(roundedRect: body, cornerWidth: phoneW * 0.15, cornerHeight: phoneW * 0.15, transform: nil))
    ctx.setFillColor(c(0x050505)); ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    ctx.addPath(CGPath(roundedRect: body.insetBy(dx: bezel * 0.25, dy: bezel * 0.25), cornerWidth: phoneW * 0.145, cornerHeight: phoneW * 0.145, transform: nil))
    ctx.setStrokeColor(c(0x48484C)); ctx.setLineWidth(bezel * 0.3); ctx.strokePath()
    ctx.addPath(CGPath(roundedRect: screen, cornerWidth: phoneW * 0.12, cornerHeight: phoneW * 0.12, transform: nil))
    ctx.clip()
    ctx.draw(shot, in: screen)
    ctx.restoreGState()
}

for i in pairs.indices.reversed() {
    let dx = offsets[i] * H
    drawPhone(pairs[i].left, centerX: W / 2 - dx, tilt: tilts[i], drop: drops[i])
    drawPhone(pairs[i].right, centerX: W / 2 + dx, tilt: -tilts[i], drop: drops[i])
}

// Centre: icon, name, tagline.
let iconSize = H * 0.21
let titleSize = H * 0.115
let taglineSize = H * 0.044
let stack = iconSize + H * 0.045 + titleSize * 1.2 + H * 0.02 + taglineSize * 1.25
var y = H / 2 + stack / 2 - iconSize

let icon = image("LifeScore/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
let iconRect = CGRect(x: W / 2 - iconSize / 2, y: y, width: iconSize, height: iconSize)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -H * 0.01), blur: H * 0.04, color: c(0x000000, 0.6))
ctx.addPath(CGPath(roundedRect: iconRect, cornerWidth: iconSize * 0.225, cornerHeight: iconSize * 0.225, transform: nil))
ctx.setFillColor(c(0x1C1C1E)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: iconRect, cornerWidth: iconSize * 0.225, cornerHeight: iconSize * 0.225, transform: nil))
ctx.clip(); ctx.draw(icon, in: iconRect)
ctx.restoreGState()

NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
func rounded(_ size: CGFloat, _ weight: NSFont.Weight) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    return NSFont(descriptor: base.fontDescriptor.withDesign(.rounded)!, size: size) ?? base
}
func drawCentered(_ text: String, font: NSFont, color: NSColor, baselineY: CGFloat) {
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.55)
    shadow.shadowBlurRadius = H * 0.02
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .shadow: shadow]
    let string = NSAttributedString(string: text, attributes: attrs)
    let size = string.size()
    string.draw(at: CGPoint(x: W / 2 - size.width / 2, y: baselineY))
}
y -= H * 0.045 + titleSize * 1.2
drawCentered("LifeScore", font: rounded(titleSize, .heavy), color: .white, baselineY: y)
y -= H * 0.02 + taglineSize * 1.25
drawCentered("Життя — RPG, а ти в ній герой", font: rounded(taglineSize, .semibold),
             color: NSColor(white: 0.82, alpha: 1), baselineY: y)

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
let type: NSBitmapImageRep.FileType = outURL.pathExtension.lowercased() == "png" ? .png : .jpeg
try! rep.representation(using: type, properties: [.compressionFactor: 0.9])!.write(to: outURL)
print("saved \(outURL.path) \(Int(W))×\(Int(H))")
