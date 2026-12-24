// Draws the app icon (1024×1024, no transparency).
// Usage: swift scripts/draw-app-icon.swift LifeScore/Assets.xcassets/AppIcon.appiconset/AppIcon.png
import AppKit
let S: CGFloat = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
// flip to SVG-like coords (y down)
ctx.translateBy(x: 0, y: S); ctx.scaleBy(x: 1, y: -1)
func c(_ h: UInt32) -> CGColor { CGColor(srgbRed: CGFloat((h>>16)&255)/255, green: CGFloat((h>>8)&255)/255, blue: CGFloat(h&255)/255, alpha: 1) }
// background graphite gradient
let grad = CGGradient(colorsSpace: cs, colors: [c(0x3A3A3D), c(0x1C1C1E)] as CFArray, locations: [0,1])!
ctx.setFillColor(c(0x1C1C1E)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S)); _ = grad

typealias P = (CGFloat, CGFloat)
func path(_ start: P, _ curves: [(P,P,P)], close: Bool) -> CGMutablePath {
  let p = CGMutablePath(); p.move(to: CGPoint(x: start.0, y: start.1))
  for (a,b,e) in curves { p.addCurve(to: CGPoint(x: e.0, y: e.1), control1: CGPoint(x: a.0, y: a.1), control2: CGPoint(x: b.0, y: b.1)) }
  if close { p.closeSubpath() }; return p
}
let hemi = path((498,268), [((470,228),(396,222),(364,258)), ((312,236),(248,276),(256,338)), ((206,368),(198,448),(238,478)),
  ((196,520),(204,600),(254,624)), ((232,690),(286,752),(350,744)), ((384,800),(468,806),(498,770))], close: true)
let folds = [
  path((466,292), [((432,276),(410,316),(376,300))], close: false),
  path((300,300), [((300,330),(330,340),(326,370)), ((322,396),(350,410),(380,400))], close: false),
  path((248,420), [((280,404),(300,440),(336,432))], close: false),
  path((476,400), [((440,404),(430,440),(450,466)), ((468,490),(440,516),(412,508))], close: false),
  path((236,520), [((270,506),(300,540),(332,528)), ((356,520),(370,540),(362,566))], close: false),
  path((474,560), [((444,580),(456,620),(424,636))], close: false),
  path((262,640), [((296,626),(316,666),(352,660))], close: false),
  path((470,700), [((440,680),(410,716),(380,700)), ((362,690),(346,706),(348,726))], close: false)]
let outline = c(0x0E0E0F)
ctx.setLineJoin(.round); ctx.setLineCap(.round)
for (fill, mirror) in [(c(0x6BA329), false), (c(0xD1263D), true)] {
  ctx.saveGState()
  ctx.translateBy(x: 512, y: 520); ctx.scaleBy(x: 1.08, y: 1.08); ctx.translateBy(x: -512, y: -520)
  if mirror { ctx.translateBy(x: S, y: 0); ctx.scaleBy(x: -1, y: 1) }
  ctx.addPath(hemi); ctx.setFillColor(fill); ctx.fillPath()
  ctx.addPath(hemi); ctx.setStrokeColor(outline); ctx.setLineWidth(24); ctx.strokePath()
  ctx.setLineWidth(19); for f in folds { ctx.addPath(f) }; ctx.strokePath()
  ctx.restoreGState()
}
let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
