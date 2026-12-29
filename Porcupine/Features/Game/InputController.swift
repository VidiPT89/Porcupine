import SwiftUI
import GameController

/// How the on-screen controls are laid out. Chosen in Settings.
struct ControlSettings: Codable, Equatable {
    /// 0.8 to 1.4 times the standard size.
    var scale = 1.0
    var opacity = 0.6
    /// Extra distance from the screen edges, in points.
    var insetX = 0.0
    var insetY = 0.0
    var leftHanded = false
    var oneTouch = false
}

/// Where the buttons sit for a given screen. Shared by the game and the Settings preview.
struct ControlLayout {
    var jumpCenter: CGPoint
    var jumpRadius: CGFloat
    var quillCenter: CGPoint
    var quillRadius: CGFloat
    var stickRest: CGPoint
    var stickRadius: CGFloat
    /// True when the stick lives on the right half.
    var mirrored: Bool

    init(size: CGSize, safe: EdgeInsets, settings: ControlSettings) {
        let s = CGFloat(settings.scale)
        let ix = CGFloat(settings.insetX), iy = CGFloat(settings.insetY)
        jumpRadius = 46 * s
        quillRadius = 38 * s
        stickRadius = 54 * s
        mirrored = settings.leftHanded
        let edge = max(safe.leading, safe.trailing, 12)
        let bottom = max(safe.bottom, 10)
        var jump = CGPoint(x: size.width - edge - 22 - jumpRadius - ix, y: size.height - bottom - 20 - jumpRadius - iy)
        var quill = CGPoint(x: jump.x - 96 * s, y: jump.y - 54 * s)
        var stick = CGPoint(x: edge + 40 + stickRadius + ix, y: size.height - bottom - 30 - stickRadius - iy)
        if mirrored {
            jump.x = size.width - jump.x
            quill.x = size.width - quill.x
            stick.x = size.width - stick.x
        }
        jumpCenter = jump
        quillCenter = quill
        stickRest = stick
    }
}

/// Gathers touch, game controller and keyboard into one input per simulation step.
@Observable
final class InputController {
    // What the overlay draws.
    private(set) var stickOrigin: CGPoint?
    private(set) var stickKnob = CGPoint.zero
    private(set) var jumpDown = false
    private(set) var quillDown = false
    /// True while a game controller is the device in use; the touch controls hide meanwhile.
    private(set) var controllerConnected = false

    var settings = ControlSettings()
    @ObservationIgnored var viewSize = CGSize(width: 800, height: 400)
    @ObservationIgnored var safeArea = EdgeInsets()
    @ObservationIgnored var onPause: (() -> Void)?

    private enum Role { case stick, jump, quill }
    @ObservationIgnored private var touches: [ObjectIdentifier: Role] = [:]
    @ObservationIgnored private var touchMoveX = 0
    @ObservationIgnored private var touchDown = false
    // A tap shorter than one step still counts once.
    @ObservationIgnored private var jumpLatch = false
    @ObservationIgnored private var quillLatch = false
    @ObservationIgnored private var hardware = InputFrame.none
    @ObservationIgnored private var pauseHeld = false

    var layout: ControlLayout {
        ControlLayout(size: viewSize, safe: safeArea, settings: settings)
    }

    // MARK: Touch

    func touchBegan(_ id: ObjectIdentifier, at p: CGPoint) {
        if controllerConnected { controllerConnected = false }
        let l = layout
        let onStickSide = l.mirrored ? p.x > viewSize.width / 2 : p.x < viewSize.width / 2
        if onStickSide {
            if settings.oneTouch {
                touches[id] = .jump
                jumpLatch = true
            } else if !touches.values.contains(.stick) {
                touches[id] = .stick
                stickOrigin = p
                stickKnob = p
                touchMoveX = 0
                touchDown = false
            }
        } else {
            // The whole button side responds: the nearer button wins.
            let toJump = hypot(p.x - l.jumpCenter.x, p.y - l.jumpCenter.y) / l.jumpRadius
            let toQuill = hypot(p.x - l.quillCenter.x, p.y - l.quillCenter.y) / l.quillRadius
            if toQuill < toJump {
                touches[id] = .quill
                quillLatch = true
            } else {
                touches[id] = .jump
                jumpLatch = true
            }
        }
        refreshButtons()
    }

    func touchMoved(_ id: ObjectIdentifier, to p: CGPoint) {
        guard touches[id] == .stick, var origin = stickOrigin else { return }
        let l = layout
        var dx = p.x - origin.x, dy = p.y - origin.y
        let d = hypot(dx, dy)
        // The base follows a thumb that drifts too far, so the stick never gets lost.
        if d > l.stickRadius {
            let pull = (d - l.stickRadius) / d
            origin.x += dx * pull
            origin.y += dy * pull
            stickOrigin = origin
            dx = p.x - origin.x
            dy = p.y - origin.y
        }
        stickKnob = p
        let dead = 13 * CGFloat(settings.scale)
        touchMoveX = dx > dead ? 1 : (dx < -dead ? -1 : 0)
        touchDown = dy > dead * 1.7 && dy > abs(dx) * 0.55
    }

    func touchEnded(_ id: ObjectIdentifier) {
        guard let role = touches.removeValue(forKey: id) else { return }
        if role == .stick {
            stickOrigin = nil
            touchMoveX = 0
            touchDown = false
        }
        refreshButtons()
    }

    func releaseAll() {
        touches.removeAll()
        stickOrigin = nil
        touchMoveX = 0
        touchDown = false
        jumpLatch = false
        quillLatch = false
        refreshButtons()
    }

    private func refreshButtons() {
        let j = touches.values.contains(.jump)
        let q = touches.values.contains(.quill)
        if j != jumpDown { jumpDown = j }
        if q != quillDown { quillDown = q }
    }

    // MARK: Controllers and keyboard

    /// Reads controllers and the keyboard. Called once per drawn frame.
    func poll() {
        var f = InputFrame.none
        var pause = false
        for c in GCController.controllers() {
            guard let pad = c.extendedGamepad else { continue }
            let x = abs(pad.leftThumbstick.xAxis.value) > abs(pad.dpad.xAxis.value) ? pad.leftThumbstick.xAxis.value : pad.dpad.xAxis.value
            let y = abs(pad.leftThumbstick.yAxis.value) > abs(pad.dpad.yAxis.value) ? pad.leftThumbstick.yAxis.value : pad.dpad.yAxis.value
            if x > 0.35 { f.moveX = 1 } else if x < -0.35 { f.moveX = -1 }
            if y < -0.5 { f.down = true }
            if pad.buttonA.isPressed { f.jump = true }
            if pad.buttonX.isPressed || pad.buttonB.isPressed || pad.rightTrigger.isPressed { f.quill = true }
            if pad.buttonMenu.isPressed { pause = true }
        }
        if (f != .none || pause) && !controllerConnected { controllerConnected = true }
        if let keys = GCKeyboard.coalesced?.keyboardInput {
            func held(_ codes: GCKeyCode...) -> Bool { codes.contains { keys.button(forKeyCode: $0)?.isPressed == true } }
            if held(.rightArrow, .keyD) { f.moveX = 1 } else if held(.leftArrow, .keyA) { f.moveX = -1 }
            if held(.downArrow, .keyS) { f.down = true }
            if held(.spacebar, .upArrow, .keyW) { f.jump = true }
            if held(.keyX, .keyK, .leftShift, .rightShift) { f.quill = true }
            if held(.escape, .keyP) { pause = true }
        }
        hardware = f
        if pause && !pauseHeld { onPause?() }
        pauseHeld = pause
    }

    /// The input for the next simulation step.
    func takeFrame() -> InputFrame {
        var f = hardware
        if touchMoveX != 0 { f.moveX = touchMoveX }
        if touchDown { f.down = true }
        if jumpDown || jumpLatch { f.jump = true }
        if quillDown || quillLatch { f.quill = true }
        jumpLatch = false
        quillLatch = false
        return f
    }
}
