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
                    // The base is a dish of frosted glass; the knob a lit bead that slides in it.
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay(Circle().fill(RadialGradient(colors: [.clear, .black.opacity(0.18)], center: .center,
                                                              startRadius: layout.stickRadius * 0.4, endRadius: layout.stickRadius)))
                        .overlay(Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.15)],
                                                                      startPoint: .top, endPoint: .bottom), lineWidth: 2))
                        .frame(width: layout.stickRadius * 2, height: layout.stickRadius * 2)
                        .position(origin)
                    Circle()
                        .fill(brand.primaryFace)
                        .overlay(Circle().fill(LinearGradient(colors: [.white.opacity(0.45), .clear], startPoint: .top, endPoint: .center)))
                        .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1.5))
                        .shadow(color: .black.opacity(0.3), radius: 5, y: 3)
                        .frame(width: layout.stickRadius * 0.86, height: layout.stickRadius * 0.86)
                        .position(knob)
                }
                button(symbol: "arrow.up", down: input.jumpDown, center: layout.jumpCenter, radius: layout.jumpRadius,
                       top: Color(hex: brand.dark ? 0xF5923A : 0xE2742A), bottom: brand.primary)
                button(symbol: "rays", down: input.quillDown, center: layout.quillCenter, radius: layout.quillRadius,
                       top: Color(hex: 0xFFC65A), bottom: brand.accent)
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

    private func button(symbol: String, down: Bool, center: CGPoint, radius: CGFloat, top: Color, bottom: Color) -> some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom))
            // A highlight across the upper half and a bright rim make it read as a domed button.
            Circle().fill(LinearGradient(colors: [.white.opacity(down ? 0.1 : 0.4), .clear], startPoint: .top, endPoint: .center))
            Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.2)], startPoint: .top, endPoint: .bottom), lineWidth: 2)
            Image(systemName: symbol)
                .font(.system(size: radius * 0.72, weight: .heavy, design: .rounded))
                .foregroundStyle(brand.onPrimary)
                .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
        }
        .frame(width: radius * 2, height: radius * 2)
        .shadow(color: bottom.opacity(down ? 0.7 : 0.35), radius: down ? 14 : 7)
        .scaleEffect(down ? 0.9 : 1)
        .animation(.spring(response: 0.18, dampingFraction: 0.6), value: down)
        .position(center)
    }
}
