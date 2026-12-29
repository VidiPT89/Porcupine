import SpriteKit

/// A pool of simple particles, reused so nothing is allocated while playing.
final class ParticleField {
    let root = SKNode()
    private var nodes: [SKSpriteNode] = []
    private var velocity: [CGVector] = []
    private var life: [CGFloat] = []
    private var total: [CGFloat] = []
    private var gravity: [CGFloat] = []
    private var growth: [CGFloat] = []
    private var baseAlpha: [CGFloat] = []
    private var next = 0

    init(capacity: Int = 160) {
        root.zPosition = Layer.effects
        for _ in 0..<capacity {
            let n = SKSpriteNode(texture: Art.dot)
            n.isHidden = true
            root.addChild(n)
            nodes.append(n)
            velocity.append(.zero)
            life.append(0)
            total.append(1)
            gravity.append(0)
            growth.append(0)
            baseAlpha.append(1)
        }
    }

    func emit(at p: CGPoint, velocity v: CGVector, color: SKColor, size: CGFloat, life l: CGFloat,
              gravity g: CGFloat = 0, growth gr: CGFloat = 0, alpha: CGFloat = 1, texture: SKTexture? = nil,
              additive: Bool = false, rotation: CGFloat = 0) {
        let i = next
        next = (next + 1) % nodes.count
        let n = nodes[i]
        n.texture = texture ?? Art.dot
        n.size = texture === Art.streak ? CGSize(width: size, height: 2.5) : CGSize(width: size, height: size)
        n.position = p
        n.color = color
        n.colorBlendFactor = 1
        n.alpha = alpha
        n.blendMode = additive ? .add : .alpha
        n.zRotation = rotation
        n.isHidden = false
        velocity[i] = v
        life[i] = l
        total[i] = l
        gravity[i] = g
        growth[i] = gr
        baseAlpha[i] = alpha
    }

    func update(dt: CGFloat) {
        for i in nodes.indices where life[i] > 0 {
            life[i] -= dt
            let n = nodes[i]
            if life[i] <= 0 {
                n.isHidden = true
                continue
            }
            velocity[i].dy -= gravity[i] * dt
            n.position.x += velocity[i].dx * dt
            n.position.y += velocity[i].dy * dt
            let k = life[i] / total[i]
            n.alpha = baseAlpha[i] * k
            if growth[i] != 0 {
                let s = max(0.5, n.size.width + growth[i] * dt)
                n.size = CGSize(width: s, height: n.texture === Art.streak ? n.size.height : s)
            }
        }
    }

    func dust(at p: CGPoint, direction: CGFloat, amount: Int, color: SKColor, rng: inout SeededRandom) {
        for _ in 0..<amount {
            emit(at: CGPoint(x: p.x + CGFloat(rng.range(-6, 6)), y: p.y + CGFloat(rng.range(0, 5))),
                 velocity: CGVector(dx: direction * CGFloat(rng.range(20, 90)) + CGFloat(rng.range(-25, 25)),
                                    dy: CGFloat(rng.range(15, 70))),
                 color: color, size: CGFloat(rng.range(5, 11)), life: CGFloat(rng.range(0.25, 0.5)),
                 gravity: -40, growth: 14, alpha: 0.7)
        }
    }

    func burst(at p: CGPoint, color: SKColor, amount: Int, speed: ClosedRange<Double>, rng: inout SeededRandom,
               size: ClosedRange<Double> = 3...6, life: ClosedRange<Double> = 0.3...0.6, gravity: CGFloat = 500,
               additive: Bool = true) {
        for _ in 0..<amount {
            let a = rng.range(0, 2 * Double.pi)
            let s = rng.range(speed.lowerBound, speed.upperBound)
            emit(at: p, velocity: CGVector(dx: cos(a) * s, dy: sin(a) * s), color: color,
                 size: CGFloat(rng.range(size.lowerBound, size.upperBound)),
                 life: CGFloat(rng.range(life.lowerBound, life.upperBound)), gravity: gravity, additive: additive)
        }
    }
}

/// The ribbon of light behind Pico. It grows with speed and with the flow level.
final class TrailNode: SKNode {
    private let ribbon = SKShapeNode()
    private var points: [CGPoint] = []
    var color = SKColor(hex: 0xF5B041) {
        didSet { ribbon.fillColor = color }
    }

    override init() {
        super.init()
        ribbon.fillColor = color
        ribbon.strokeColor = .clear
        ribbon.blendMode = .add
        ribbon.zPosition = Layer.pico - 5
        addChild(ribbon)
    }

    required init?(coder: NSCoder) { nil }

    func reset() {
        points.removeAll()
        ribbon.path = nil
    }

    /// `strength` 0 hides the trail; 1 is the full Aurora ribbon.
    func update(head: CGPoint, strength: CGFloat) {
        let maxPoints = Int(6 + 26 * strength)
        points.insert(head, at: 0)
        while points.count > maxPoints { points.removeLast() }
        guard strength > 0.02, points.count >= 3 else {
            ribbon.path = nil
            return
        }
        // Build a tapering band around the recent positions.
        var leftSide: [CGPoint] = []
        var rightSide: [CGPoint] = []
        let width = 5 + 9 * strength
        for i in 0..<points.count {
            let a = points[max(0, i - 1)], b = points[min(points.count - 1, i + 1)]
            let dx = b.x - a.x, dy = b.y - a.y
            let d = max(0.001, hypot(dx, dy))
            let k = 1 - CGFloat(i) / CGFloat(points.count - 1)
            let w = width * k
            let nx = -dy / d * w, ny = dx / d * w
            leftSide.append(CGPoint(x: points[i].x + nx, y: points[i].y + ny))
            rightSide.append(CGPoint(x: points[i].x - nx, y: points[i].y - ny))
        }
        let p = CGMutablePath()
        p.addLines(between: leftSide + rightSide.reversed())
        p.closeSubpath()
        ribbon.path = p
        ribbon.alpha = 0.28 + 0.4 * strength
    }
}
