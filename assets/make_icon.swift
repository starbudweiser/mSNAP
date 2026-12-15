// mSNAP — Icône 2 : Coins de Capture Ardoise (Flat Design, style suite mETAS/mTAPES/mSLICE).
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png"
let cs = CGColorSpace(name: CGColorSpace.sRGB)!

func rgb(_ v: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255, blue: CGFloat(v & 0xff) / 255, alpha: 1)
}

let ctx = CGContext(
    data: nil, width: 1024, height: 1024,
    bitsPerComponent: 8, bytesPerRow: 0, space: cs,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!

// Fond ambre commun aux outils mTRIM, mSOUND, mSLICE et mSNAP ; symboles encre (contraste 8,4:1).
let slate = rgb(0xE8A257)
let orange = rgb(0x1C1408)
let sand = rgb(0x1C1408)

// Squircle 824x824 centré (identique à mSLICE / mETAS / mTAPES)
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: tile, cornerWidth: 186, cornerHeight: 186, transform: nil))
ctx.clip()
ctx.setFillColor(slate)
ctx.fill(tile)

// Coins de recadrage / capture (orange)
ctx.setStrokeColor(orange)
ctx.setLineWidth(46)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)

let lo: CGFloat = 276
let hi: CGFloat = 748
let arm: CGFloat = 94

let corners: [[CGPoint]] = [
    [CGPoint(x: lo, y: hi - arm), CGPoint(x: lo, y: hi), CGPoint(x: lo + arm, y: hi)],
    [CGPoint(x: hi - arm, y: hi), CGPoint(x: hi, y: hi), CGPoint(x: hi, y: hi - arm)],
    [CGPoint(x: lo, y: lo + arm), CGPoint(x: lo, y: lo), CGPoint(x: lo + arm, y: lo)],
    [CGPoint(x: hi - arm, y: lo), CGPoint(x: hi, y: lo), CGPoint(x: hi, y: lo + arm)]
]
for pts in corners {
    let p = CGMutablePath()
    p.move(to: pts[0])
    p.addLine(to: pts[1])
    p.addLine(to: pts[2])
    ctx.addPath(p)
    ctx.strokePath()
}

// Cadre photogramme en contour et point central. Pas de grand aplat sombre : macOS assombrit les icônes à fort aplat sombre quand le style d'icônes « sombre » est choisi (mesuré : plus grand bloc sombre ≤ 5,4 % de la tuile pour rester ambre).
ctx.setStrokeColor(sand)
ctx.setLineWidth(34)
ctx.addPath(CGPath(roundedRect: CGRect(x: 372, y: 372, width: 280, height: 280), cornerWidth: 44, cornerHeight: 44, transform: nil))
ctx.strokePath()
ctx.setFillColor(orange)
ctx.fillEllipse(in: CGRect(x: 462, y: 462, width: 100, height: 100))
ctx.restoreGState()

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("OK : \(out)")
