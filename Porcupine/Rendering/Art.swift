import SpriteKit
import UIKit

/// Small textures drawn once in code and shared by every node that uses them.
enum Art {
    private static var cache: [String: SKTexture] = [:]

    /// Draws into a y-up canvas whose origin is the centre of the image.
    static func texture(_ key: String, size: CGSize, draw: @escaping (CGContext) -> Void) -> SKTexture {
        if let t = cache[key] { return t }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let c = ctx.cgContext
            c.translateBy(x: size.width / 2, y: size.height / 2)
            c.scaleBy(x: 1, y: -1)
            draw(c)
        }
        let t = SKTexture(image: image)
        cache[key] = t
        return t
    }

    static func gradient(_ key: String, top: SKColor, bottom: SKColor) -> SKTexture {
        if let t = cache[key] { return t }
        let size = CGSize(width: 4, height: 256)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                               colors: [top.cgColor, bottom.cgColor] as CFArray, locations: [0, 1])!
            ctx.cgContext.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
        }
        let t = SKTexture(image: image)
        cache[key] = t
        return t
    }

    static var softDot: SKTexture {
        texture("softDot", size: CGSize(width: 32, height: 32)) { c in
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                               colors: [UIColor(white: 1, alpha: 1).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray,
                               locations: [0, 1])!
            c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 16, options: [])
        }
    }

    static var dot: SKTexture {
        texture("dot", size: CGSize(width: 16, height: 16)) { c in
            c.setFillColor(UIColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: -7, y: -7, width: 14, height: 14))
        }
    }

    static var streak: SKTexture {
        texture("streak", size: CGSize(width: 64, height: 4)) { c in
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                               colors: [UIColor(white: 1, alpha: 0).cgColor, UIColor(white: 1, alpha: 1).cgColor] as CFArray,
                               locations: [0, 1])!
            c.clip(to: CGRect(x: -32, y: -1.5, width: 64, height: 3))
            c.drawLinearGradient(g, start: CGPoint(x: -32, y: 0), end: CGPoint(x: 32, y: 0), options: [])
        }
    }

    /// A sun-gilded chestnut: the common pickup.
    static var chestnut: SKTexture {
        texture("chestnut", size: CGSize(width: 26, height: 26)) { c in
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 0, y: 10))
            body.addCurve(to: CGPoint(x: 0, y: -9), control1: CGPoint(x: 14, y: 6), control2: CGPoint(x: 11, y: -9))
            body.addCurve(to: CGPoint(x: 0, y: 10), control1: CGPoint(x: -11, y: -9), control2: CGPoint(x: -14, y: 6))
            c.addPath(body)
            c.setFillColor(UIColor(hex: 0x8A4B1F).cgColor)
            c.fillPath()
            c.addPath(body)
            c.clip()
            c.setFillColor(UIColor(hex: 0xF5B041).cgColor)
            c.fillEllipse(in: CGRect(x: -3, y: -1, width: 15, height: 15))
            c.setFillColor(UIColor(hex: 0xFFE3A1).cgColor)
            c.fillEllipse(in: CGRect(x: 2, y: 3, width: 6, height: 6))
            c.setFillColor(UIColor(hex: 0xE9D3AE).cgColor)
            c.fillEllipse(in: CGRect(x: -9, y: -14, width: 18, height: 9))
        }
    }

    /// A chestnut burr: spiky husk that only opens for a curled Pico.
    static var burr: SKTexture {
        texture("burr", size: CGSize(width: 52, height: 52)) { c in
            c.setFillColor(UIColor(hex: 0x6E8F3A).cgColor)
            for i in 0..<16 {
                let a = CGFloat(i) / 16 * 2 * .pi
                let p = CGMutablePath()
                p.move(to: CGPoint(x: cos(a - 0.2) * 14, y: sin(a - 0.2) * 14))
                p.addLine(to: CGPoint(x: cos(a) * 24, y: sin(a) * 24))
                p.addLine(to: CGPoint(x: cos(a + 0.2) * 14, y: sin(a + 0.2) * 14))
                c.addPath(p)
            }
            c.fillPath()
            c.setFillColor(UIColor(hex: 0x86A948).cgColor)
            c.fillEllipse(in: CGRect(x: -16, y: -16, width: 32, height: 32))
            c.setFillColor(UIColor(hex: 0x8A4B1F).cgColor)
            c.fillEllipse(in: CGRect(x: -7, y: -5, width: 14, height: 11))
            c.setFillColor(UIColor(hex: 0xF5B041).cgColor)
            c.fillEllipse(in: CGRect(x: -2, y: -1, width: 6, height: 5))
        }
    }

    /// A spark of Lume: a four-pointed light.
    static var spark: SKTexture {
        texture("spark", size: CGSize(width: 44, height: 44)) { c in
            let star = CGMutablePath()
            for i in 0..<8 {
                let a = CGFloat(i) / 8 * 2 * .pi + .pi / 2
                let r: CGFloat = i % 2 == 0 ? 19 : 6
                let p = CGPoint(x: cos(a) * r, y: sin(a) * r)
                if i == 0 { star.move(to: p) } else { star.addLine(to: p) }
            }
            star.closeSubpath()
            c.addPath(star)
            c.setFillColor(UIColor(hex: 0xFFE9B0).cgColor)
            c.fillPath()
            c.setFillColor(UIColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: -5, y: -5, width: 10, height: 10))
        }
    }

    /// A loop of climbing rope hanging from a peg: the hook point.
    static var ring: SKTexture {
        texture("ring", size: CGSize(width: 40, height: 52)) { c in
            c.setStrokeColor(UIColor(hex: 0x6B4A36).cgColor)
            c.setLineWidth(3)
            c.move(to: CGPoint(x: 0, y: 24))
            c.addLine(to: CGPoint(x: 0, y: 12))
            c.strokePath()
            c.setStrokeColor(UIColor(hex: 0xE8702A).cgColor)
            c.setLineWidth(5)
            c.strokeEllipse(in: CGRect(x: -12, y: -12, width: 24, height: 24))
            c.setStrokeColor(UIColor(hex: 0xFBE3C8).cgColor)
            c.setLineWidth(1.6)
            c.setLineDash(phase: 0, lengths: [3, 5])
            c.strokeEllipse(in: CGRect(x: -12, y: -12, width: 24, height: 24))
        }
    }

    static var springPad: SKTexture {
        texture("spring", size: CGSize(width: 44, height: 30)) { c in
            c.setStrokeColor(UIColor(hex: 0x8E6A2A).cgColor)
            c.setLineWidth(3)
            c.setLineJoin(.round)
            c.move(to: CGPoint(x: -10, y: -13))
            for i in 0..<5 {
                c.addLine(to: CGPoint(x: i % 2 == 0 ? 10 : -10, y: -13 + CGFloat(i + 1) * 4))
            }
            c.strokePath()
            c.setFillColor(UIColor(hex: 0xE8702A).cgColor)
            c.addPath(CGPath(roundedRect: CGRect(x: -19, y: 6, width: 38, height: 8), cornerWidth: 4, cornerHeight: 4, transform: nil))
            c.fillPath()
            c.setFillColor(UIColor(hex: 0xFFD9B0).cgColor)
            c.addPath(CGPath(roundedRect: CGRect(x: -13, y: 10, width: 26, height: 2.4), cornerWidth: 1.2, cornerHeight: 1.2, transform: nil))
            c.fillPath()
        }
    }

    /// Thorns: a row of sharp triangles, recognisable by shape alone.
    static var thorns: SKTexture {
        texture("thorns", size: CGSize(width: 32, height: 20)) { c in
            c.setFillColor(UIColor(hex: 0x3A2A33).cgColor)
            for i in 0..<4 {
                let x = -16 + CGFloat(i) * 8
                c.move(to: CGPoint(x: x, y: -10))
                c.addLine(to: CGPoint(x: x + 4, y: 9))
                c.addLine(to: CGPoint(x: x + 8, y: -10))
            }
            c.fillPath()
            c.setFillColor(UIColor(hex: 0xD9D2C8).cgColor)
            for i in 0..<4 {
                let x = -16 + CGFloat(i) * 8
                c.move(to: CGPoint(x: x + 2.8, y: 3))
                c.addLine(to: CGPoint(x: x + 4, y: 9))
                c.addLine(to: CGPoint(x: x + 5.2, y: 3))
            }
            c.fillPath()
        }
    }

    static func power(_ kind: PowerKind) -> SKTexture {
        texture("power-\(kind.rawValue)", size: CGSize(width: 40, height: 40)) { c in
            c.setFillColor(UIColor(hex: 0x1B1512, alpha: 0.85).cgColor)
            c.fillEllipse(in: CGRect(x: -18, y: -18, width: 36, height: 36))
            c.setStrokeColor(UIColor(hex: 0xF5B041).cgColor)
            c.setLineWidth(2.5)
            c.strokeEllipse(in: CGRect(x: -17, y: -17, width: 34, height: 34))
            c.setLineCap(.round)
            c.setLineJoin(.round)
            switch kind {
            case .magnet:
                c.setStrokeColor(UIColor(hex: 0xE8702A).cgColor)
                c.setLineWidth(5)
                c.addArc(center: CGPoint(x: 0, y: -1), radius: 7, startAngle: 0, endAngle: .pi, clockwise: true)
                c.strokePath()
                c.move(to: CGPoint(x: -7, y: -1)); c.addLine(to: CGPoint(x: -7, y: 8))
                c.move(to: CGPoint(x: 7, y: -1)); c.addLine(to: CGPoint(x: 7, y: 8))
                c.strokePath()
            case .shell:
                c.setFillColor(UIColor(hex: 0x8A4B1F).cgColor)
                c.addArc(center: CGPoint(x: 0, y: -4), radius: 11, startAngle: 0, endAngle: .pi, clockwise: false)
                c.fillPath()
                c.setStrokeColor(UIColor(hex: 0xF5B041).cgColor)
                c.setLineWidth(2)
                c.move(to: CGPoint(x: 0, y: -4)); c.addLine(to: CGPoint(x: 0, y: 7))
                c.move(to: CGPoint(x: -6, y: -4)); c.addLine(to: CGPoint(x: -4, y: 5))
                c.move(to: CGPoint(x: 6, y: -4)); c.addLine(to: CGPoint(x: 4, y: 5))
                c.strokePath()
            case .wind:
                c.setStrokeColor(UIColor(hex: 0xBFE3E6).cgColor)
                c.setLineWidth(3)
                for (i, y) in [6.0, 0.0, -6.0].enumerated() {
                    let w: CGFloat = i == 1 ? 10 : 7
                    c.move(to: CGPoint(x: -w, y: y))
                    c.addQuadCurve(to: CGPoint(x: w, y: y), control: CGPoint(x: 0, y: y + 4))
                }
                c.strokePath()
            case .ember:
                let flame = CGMutablePath()
                flame.move(to: CGPoint(x: 0, y: 11))
                flame.addCurve(to: CGPoint(x: 0, y: -10), control1: CGPoint(x: 12, y: 2), control2: CGPoint(x: 9, y: -10))
                flame.addCurve(to: CGPoint(x: 0, y: 11), control1: CGPoint(x: -9, y: -10), control2: CGPoint(x: -8, y: 0))
                c.addPath(flame)
                c.setFillColor(UIColor(hex: 0xE8702A).cgColor)
                c.fillPath()
                c.setFillColor(UIColor(hex: 0xFFE3A1).cgColor)
                c.fillEllipse(in: CGRect(x: -3.5, y: -8, width: 7, height: 9))
            }
        }
    }
}

extension Vec2 {
    var cg: CGPoint { CGPoint(x: x, y: y) }
}
