import SwiftUI

/// Draws the on-screen stick and buttons. Touches are read by the game scene underneath.
struct TouchControlsView: View {
    let input: InputController
    let brand: Brand
    /// In the Settings preview the stick is always shown at rest.
    var preview = false

    var body: some View {
        GeometryReader { geo in
            let layout = ControlLayout(size: geo.size, safe: preview ? EdgeInsets() : geo.safeAreaInsets, settings: input.settings)
            let opacity = input.settings.opacity
            ZStack {
                if !input.settings.oneTouch {
                    let origin = input.stickOrigin ?? layout.stickRest
                    let knob = input.stickOrigin == nil ? origin : clampKnob(input.stickKnob, origin: origin, radius: layout.stickRadius)
                    Circle()
                        .strokeBorder(brand.text.opacity(0.55), lineWidth: 2)
                        .background(Circle().fill(brand.surface.opacity(0.35)))
                        .frame(width: layout.stickRadius * 2, height: layout.stickRadius * 2)
                        .position(origin)
                    Circle()
                        .fill(brand.primary.opacity(0.9))
                        .frame(width: layout.stickRadius * 0.86, height: layout.stickRadius * 0.86)
                        .position(knob)
                }
                button(symbol: "arrow.up", down: input.jumpDown, center: layout.jumpCenter, radius: layout.jumpRadius, fill: brand.primary)
                button(symbol: "rays", down: input.quillDown, center: layout.quillCenter, radius: layout.quillRadius, fill: brand.accent)
            }
            .opacity(opacity)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func clampKnob(_ p: CGPoint, origin: CGPoint, radius: CGFloat) -> CGPoint {
        let dx = p.x - origin.x, dy = p.y - origin.y
        let d = hypot(dx, dy)
        guard d > radius * 0.7 else { return p }
        let k = radius * 0.7 / d
        return CGPoint(x: origin.x + dx * k, y: origin.y + dy * k)
    }

    private func button(symbol: String, down: Bool, center: CGPoint, radius: CGFloat, fill: Color) -> some View {
        ZStack {
            Circle().fill(fill.opacity(down ? 1 : 0.82))
            Circle().strokeBorder(brand.text.opacity(0.6), lineWidth: 2)
            Image(systemName: symbol)
                .font(.system(size: radius * 0.72, weight: .heavy, design: .rounded))
                .foregroundStyle(brand.onPrimary)
        }
        .frame(width: radius * 2, height: radius * 2)
        .scaleEffect(down ? 0.9 : 1)
        .animation(.spring(response: 0.18, dampingFraction: 0.6), value: down)
        .position(center)
    }
}
