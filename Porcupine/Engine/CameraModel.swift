import Foundation

/// Where the camera looks and how far it pulls back. Pure maths, so it can be tested without a screen.
struct CameraModel {
    var center: Vec2
    /// 1 shows the standard 400 pt of height; higher values show more.
    var zoom = 1.0
    private var lookAhead = 0.0
    private var lookDown = 0.0

    /// When true the camera keeps still for comfort: no look-ahead swing and no zoom.
    var reducedMotion = false

    static let maxZoomOut = 1.2
    static let lookAheadDistance = 150.0
    static let verticalDeadZone = 46.0

    init(center: Vec2) {
        self.center = center
    }

    /// Size of the visible world for a screen of the given aspect ratio (width / height).
    func visibleSize(aspect: Double) -> Vec2 {
        let h = Tuning.viewHeight * zoom
        return Vec2(h * aspect, h)
    }

    mutating func snap(to player: PlayerState, bounds: Rect, aspect: Double) {
        lookAhead = 0
        zoom = 1
        center = player.pos + Vec2(0, 84)
        clampTo(bounds, aspect: aspect)
    }

    mutating func update(dt: Double, player: PlayerState, bounds: Rect, aspect: Double) {
        let velocity = player.grounded ? player.normal.right * player.gs : player.vel
        let speed = velocity.length

        // Look ahead in the direction of travel, so dangers show up early.
        let wantAhead = reducedMotion ? 0 : clamp(velocity.x * 0.42, -Self.lookAheadDistance, Self.lookAheadDistance)
        lookAhead += (wantAhead - lookAhead) * min(1, dt * 2.6)

        // Pull back up to 20% at high speed.
        let fast = clamp((speed - 300) / 300, 0, 1)
        let wantZoom = reducedMotion ? 1 : 1 + (Self.maxZoomOut - 1) * fast * fast * (3 - 2 * fast)
        zoom += (wantZoom - zoom) * min(1, dt * (wantZoom > zoom ? 1.6 : 0.9))

        let targetX = player.pos.x + lookAhead
        center.x += (targetX - center.x) * min(1, dt * 9)

        // Vertically, hold still inside a dead zone so jumps do not shake the view.
        let restY = player.pos.y + 84
        // A fast fall looks down to show the landing.
        let wantDown = !player.grounded && velocity.y < -420 ? -70.0 : 0
        lookDown += (wantDown - lookDown) * min(1, dt * 3)
        let goalY = restY + lookDown
        let dy = goalY - center.y
        if player.grounded || player.isGripping {
            center.y += dy * min(1, dt * 5)
        } else if abs(dy) > Self.verticalDeadZone {
            let excess = dy - sign(dy) * Self.verticalDeadZone
            center.y += excess * min(1, dt * 10)
        }
        clampTo(bounds, aspect: aspect)
    }

    private mutating func clampTo(_ bounds: Rect, aspect: Double) {
        let size = visibleSize(aspect: aspect)
        let halfW = size.x / 2, halfH = size.y / 2
        if bounds.width > size.x {
            center.x = clamp(center.x, bounds.minX + halfW, bounds.maxX - halfW)
        } else {
            center.x = bounds.center.x
        }
        if bounds.height > size.y {
            center.y = clamp(center.y, bounds.minY + halfH, bounds.maxY - halfH)
        }
    }
}
