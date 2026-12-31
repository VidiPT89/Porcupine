import Foundation

/// Every number that shapes how Pico moves lives here.
/// A few are variables so the debug tuning panel can change them while playing; release builds never write them.
enum Tuning {
    /// Bumped whenever a change alters simulation results; stored ghosts from other versions are discarded.
    static let engineVersion = 9

    // MARK: Time and scale
    static let stepRate = 120.0
    static let dt = 1.0 / stepRate
    static let viewHeight = 400.0
    static let tile = 32.0
    static let bodyRadius = 16.0

    // MARK: Running
    static var maxRunFlat = 360.0
    static var maxRunDownhill = 520.0
    static var maxRoll = 620.0
    static var groundAccel = 520.0
    static var airAccel = 700.0
    static var brake = 1600.0
    static var friction = 420.0
    static let rollFriction = 90.0
    static let rollBrake = 320.0
    /// Rolling friction applies only where the surface normal is at least this upright.
    static let rollFrictionNormalY = 0.97
    /// How much of the flat top speed a full vertical climb would take from running legs.
    static let climbPenalty = 0.9
    /// Gentle drag that brings a runner back to flat top speed after a descent.
    static let overspeedDrag = 70.0

    // MARK: Air
    static var gravity = 1500.0
    static var jumpSpeed = 640.0
    static var jumpCutSpeed = 260.0
    static let maxFallSpeed = 900.0

    // MARK: Slopes
    static let slopeRun = 450.0
    static let slopeRollDown = 900.0
    static let slopeRollUp = 300.0
    static let stickMinSpeed = 240.0
    /// How much of the usual uphill slowdown applies on the way up a loop.
    static let loopClimbEase = 0.25
    /// Inside a loop Pico holds on at lower speeds than on any other ceiling.
    static let loopStickSpeed = 170.0
    /// Below this vertical normal component a surface counts as steep.
    static let steepNormalY = 0.7
    /// Below this the surface is an overhang and slow movers fall off.
    static let overhangNormalY = 0.05
    static let slipLockTime = 0.5

    // MARK: Rolling and dash
    static let rollMinSpeed = 60.0
    static let unrollSpeed = 30.0
    static let dashSpeeds = [400.0, 500.0, 600.0]
    static let dashChargeTimes = [0.18, 0.5, 0.85]

    // MARK: Quill moves
    static let hookRange = 160.0
    static let hookMinRope = 56.0
    static let hookSwingAccel = 260.0
    static let hookReleaseBoost = 1.06
    static let hookCooldown = 0.3
    static let hookMinSwing = 0.22
    /// Jumping this close to a ring is enough to catch it, without the quill button.
    static let autoHookRange = 125.0
    /// Letting go of a ring with another one this close ahead throws Pico towards it.
    static let hookChainReach = 400.0
    static let hookChainSpeed = 440.0
    /// The throw aims this far below the next ring, well inside its catching range.
    static let hookChainDrop = 70.0
    /// Letting go of a ring while pushing a way always sends Pico at least this fast that way and upwards.
    static let hookLeap = Vec2(400, 400)
    static let gripTime = 1.2
    static let gripReach = 7.0
    /// Gripping without the button: how close the wall must be, how fast Pico must be closing on it, and how long after leaving the ground.
    /// Shortest time between two presses of jump that each wind the dash.
    static let dashWindGap = 0.12
    /// A jump off sloping ground always rises with at least this share of the full jump speed,
    /// so running downhill never turns a jump into a hop.
    static let minJumpShare = 0.8
    static let autoGripReach = 5.0
    static let autoGripSpeed = 30.0
    static let autoGripDelay = 0.06
    /// The wall must still be there this far above Pico for him to cling without the button.
    static let autoGripHeadroom = 56.0
    static let wallJumpOut = 330.0
    static let wallJumpUp = 600.0
    static let burstRadius = 78.0
    static let burstLift = 260.0

    // MARK: Hidden assists
    static var coyoteTime = 0.1
    static var jumpBufferTime = 0.12
    /// How much longer both jump windows last with forgiving jumps on.
    static let easyJumpFactor = 2.2
    static let cornerCorrection = 6.0
    static let groundSnap = 14.0

    // MARK: Health
    static let maxQuills = 5
    static let chestnutsPerQuill = 20
    static let invulnerableTime = 1.5
    static let hurtLockTime = 0.3
    static let hurtKnockback = Vec2(190, 300)
    static let respawnQuills = 3

    // MARK: Pickups and powers
    static let pickupRadius = 22.0
    static let magnetRadius = 120.0
    static let powerTime = 10.0
    static let burrChestnuts = 10
    static let springSpeed = 820.0

    // MARK: Endless Run
    static let chaserStartSpeed = 230.0
    static let chaserAccel = 3.2
    static let chaserMaxSpeed = 560.0
    static let chaserMaxLead = 900.0
    /// Seconds before the storm sets off.
    static let chaserHeadStart = 2.5
    /// The wave of a tide level keeps one steady pace, a little slower than a flat run.
    static let tideSpeed = 285.0
    static let tideLead = 760.0

    // MARK: Flow
    static let flowIdleSpeed = 150.0
    static let flowIdleDecay = 0.7
    static let flowQuietTime = 2.5
    static let flowQuietDecay = 0.18
}
