// Draws the app icon. Usage: swift scripts/make-icon.swift <output.png>
import AppKit

let side = 1024
let space = CGColorSpaceCreateDeviceRGB()
guard let c = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { exit(1) }

func rgb(_ hex: UInt32) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

// Warm sky.
let sky = CGGradient(colorsSpace: space, colors: [rgb(0xF5B041), rgb(0xE8702A), rgb(0xC2541A)] as CFArray, locations: [0, 0.55, 1])!
c.drawLinearGradient(sky, start: CGPoint(x: 0, y: 1024), end: CGPoint(x: 0, y: 0), options: [])
// A low sun behind the hill.
let glow = CGGradient(colorsSpace: space, colors: [CGColor(red: 1, green: 0.95, blue: 0.75, alpha: 0.9), CGColor(red: 1, green: 0.9, blue: 0.6, alpha: 0)] as CFArray,
                      locations: [0, 1])!
c.drawRadialGradient(glow, startCenter: CGPoint(x: 720, y: 640), startRadius: 0, endCenter: CGPoint(x: 720, y: 640), endRadius: 460, options: [])

// The slope Pico rolls down.
c.setFillColor(rgb(0x3E7461))
c.move(to: CGPoint(x: 0, y: 0))
c.addLine(to: CGPoint(x: 0, y: 470))
c.addCurve(to: CGPoint(x: 1024, y: 150), control1: CGPoint(x: 360, y: 430), control2: CGPoint(x: 700, y: 210))
c.addLine(to: CGPoint(x: 1024, y: 0))
c.closePath()
c.fillPath()
c.setFillColor(rgb(0x9CCB6B))
c.move(to: CGPoint(x: 0, y: 470))
c.addCurve(to: CGPoint(x: 1024, y: 150), control1: CGPoint(x: 360, y: 430), control2: CGPoint(x: 700, y: 210))
c.addLine(to: CGPoint(x: 1024, y: 118))
c.addCurve(to: CGPoint(x: 0, y: 438), control1: CGPoint(x: 700, y: 178), control2: CGPoint(x: 360, y: 398))
c.closePath()
c.fillPath()

// Pico, curled, tilted into the slope.
let centre = CGPoint(x: 500, y: 560)
c.translateBy(x: centre.x, y: centre.y)
c.rotate(by: -0.3)

// Quills fan out over his back, dark with amber tips.
for i in 0..<13 {
    let a = CGFloat(i) / 12 * 3.5 + 0.35
    c.saveGState()
    c.rotate(by: a)
    let length: CGFloat = i % 2 == 0 ? 400 : 350
    c.setFillColor(rgb(0x1C1512))
    c.move(to: CGPoint(x: 150, y: -46))
    c.addLine(to: CGPoint(x: length, y: 0))
    c.addLine(to: CGPoint(x: 150, y: 46))
    c.closePath()
    c.fillPath()
    c.setFillColor(rgb(0xFFD27A))
    c.move(to: CGPoint(x: length - 96, y: -13))
    c.addLine(to: CGPoint(x: length, y: 0))
    c.addLine(to: CGPoint(x: length - 96, y: 13))
    c.closePath()
    c.fillPath()
    c.restoreGState()
}
// Body, belly and face.
c.setFillColor(rgb(0x4A3024))
c.fillEllipse(in: CGRect(x: -250, y: -250, width: 500, height: 500))
c.setFillColor(rgb(0xF3E2C4))
c.fillEllipse(in: CGRect(x: -210, y: -235, width: 330, height: 300))
c.setFillColor(rgb(0x4A3024))
c.fillEllipse(in: CGRect(x: -250, y: -60, width: 400, height: 310))
// Snout.
c.setFillColor(rgb(0xF3E2C4))
c.move(to: CGPoint(x: -190, y: 40))
c.addCurve(to: CGPoint(x: -330, y: -70), control1: CGPoint(x: -280, y: 40), control2: CGPoint(x: -330, y: -20))
c.addCurve(to: CGPoint(x: -150, y: -130), control1: CGPoint(x: -300, y: -120), control2: CGPoint(x: -220, y: -140))
c.closePath()
c.fillPath()
c.setFillColor(rgb(0x1A1210))
c.fillEllipse(in: CGRect(x: -356, y: -100, width: 56, height: 56))
// Eye with a spark of light.
c.setFillColor(rgb(0xFFFFFF))
c.fillEllipse(in: CGRect(x: -210, y: -20, width: 96, height: 96))
c.setFillColor(rgb(0x1A1210))
c.fillEllipse(in: CGRect(x: -202, y: -4, width: 62, height: 62))
c.setFillColor(rgb(0xFFFFFF))
c.fillEllipse(in: CGRect(x: -186, y: 30, width: 20, height: 20))
// Scarf.
c.setStrokeColor(rgb(0xE8702A))
c.setLineWidth(52)
c.setLineCap(.round)
c.move(to: CGPoint(x: -130, y: -196))
c.addCurve(to: CGPoint(x: 96, y: -60), control1: CGPoint(x: -40, y: -180), control2: CGPoint(x: 60, y: -130))
c.strokePath()
c.setStrokeColor(rgb(0xC2541A))
c.setLineWidth(40)
c.move(to: CGPoint(x: 96, y: -60))
c.addLine(to: CGPoint(x: 210, y: -120))
c.strokePath()

guard let image = c.makeImage(), CommandLine.arguments.count > 1 else { exit(1) }
let rep = NSBitmapImageRep(cgImage: image)
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
