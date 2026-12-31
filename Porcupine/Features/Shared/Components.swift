import SwiftUI

/// Buttons sink a little under the finger and spring back.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// A button with thickness: the face rests on a darker edge and is pushed down onto it by the finger.
struct RaisedStyle<S: InsettableShape>: ButtonStyle {
    let shape: S
    let face: AnyShapeStyle
    let edge: Color
    let border: Color
    var depth: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed ? depth - 1 : 0
        configuration.label
            .offset(y: down)
            .background {
                ZStack {
                    shape.fill(edge).offset(y: depth)
                    shape.fill(face)
                        // A band of light along the top edge makes the face read as rounded.
                        .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.28), .clear], startPoint: .top, endPoint: .center)))
                        .overlay(shape.strokeBorder(border, lineWidth: 1.5))
                        .offset(y: down)
                }
            }
            .padding(.bottom, depth)
            .shadow(color: .black.opacity(configuration.isPressed ? 0.1 : 0.22), radius: configuration.isPressed ? 3 : 9, y: configuration.isPressed ? 2 : 6)
            .animation(.spring(response: 0.2, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

extension Brand {
    /// The warm gradient of the main action.
    var primaryFace: AnyShapeStyle {
        AnyShapeStyle(LinearGradient(colors: [Color(hex: dark ? 0xF5923A : 0xE2742A), primary], startPoint: .top, endPoint: .bottom))
    }
    var primaryEdge: Color { Color(hex: dark ? 0x8F3F12 : 0x7F3209) }
    var surfaceFace: AnyShapeStyle { AnyShapeStyle(surface.opacity(0.95)) }
    var surfaceEdge: Color { Color(hex: dark ? 0x060403 : 0xC9B79F) }
}

struct BigButton: View {
    enum Kind { case primary, secondary }

    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let title: String
    /// A smaller line under the title, saying where the button leads.
    var subtitle: String?
    var icon: String?
    var kind = Kind.secondary
    var identifier: String?
    let action: () -> Void

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        let primary = kind == .primary
        Button {
            app.click()
            action()
        } label: {
            HStack(spacing: 10) {
                if let icon { Image(systemName: icon).font(.system(.title3, design: .rounded).weight(.bold)) }
                VStack(spacing: 1) {
                    Text(verbatim: title)
                        .font(.system(primary ? .title2 : .title3, design: .rounded).weight(.heavy))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if let subtitle {
                        Text(verbatim: subtitle)
                            .font(.system(.footnote, design: .rounded).weight(.semibold))
                            .opacity(0.85)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
            }
            .foregroundStyle(primary ? brand.onPrimary : brand.text)
            .padding(.horizontal, 22)
            .padding(.vertical, primary ? (subtitle == nil ? 16 : 11) : 12)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(RaisedStyle(shape: RoundedRectangle(cornerRadius: 18, style: .continuous),
                                 face: primary ? brand.primaryFace : brand.surfaceFace,
                                 edge: primary ? brand.primaryEdge : brand.surfaceEdge,
                                 border: primary ? brand.accent.opacity(0.8) : brand.outline))
        .accessibilityIdentifier(identifier ?? title)
    }
}

/// A square button with a symbol over a short label, for the rows of destinations on the home screen.
struct TileButton: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let title: String
    let icon: String
    let identifier: String
    let action: () -> Void

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        Button {
            app.click()
            action()
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(brand.primary)
                Text(verbatim: title)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(brand.text)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .allowsTightening(true)
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 68)
        }
        .buttonStyle(RaisedStyle(shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                                 face: brand.surfaceFace, edge: brand.surfaceEdge, border: brand.outline, depth: 4))
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityIdentifier(identifier)
    }
}

/// A round button with only a symbol; the label is read by VoiceOver.
struct IconButton: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let icon: String
    let label: String
    var identifier: String?
    var back = false
    let action: () -> Void

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        Button {
            app.click(back: back)
            action()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .foregroundStyle(brand.text)
                .frame(width: 48, height: 48)
        }
        .buttonStyle(RaisedStyle(shape: Circle(), face: brand.surfaceFace, edge: brand.surfaceEdge, border: brand.outline, depth: 4))
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityIdentifier(identifier ?? label)
    }
}

/// Frosted glass with a lit rim: what cards and panels are made of, so the landscape shows through.
struct Glass: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var radius: CGFloat = 22
    var lift: CGFloat = 14

    func body(content: Content) -> some View {
        let brand = Brand(dark: scheme == .dark)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(brand.surface.opacity(scheme == .dark ? 0.72 : 0.8), in: shape)
            .background(.ultraThinMaterial, in: shape)
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(scheme == .dark ? 0.22 : 0.9), brand.outline],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.2), radius: lift, y: lift * 0.45)
    }
}

extension View {
    func glass(radius: CGFloat = 22, lift: CGFloat = 14) -> some View { modifier(Glass(radius: radius, lift: lift)) }
}

struct Panel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(18)
            .glass(radius: 24, lift: 18)
    }
}

/// One of the Lumes' lanterns, lit or dark. The shape changes too, so it never relies on colour alone.
struct LumeIcon: View {
    @Environment(\.colorScheme) private var scheme
    let lit: Bool
    var size: CGFloat = 22

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            if lit {
                Circle().fill(brand.accent.opacity(0.35)).frame(width: size * 1.5, height: size * 1.5).blur(radius: size * 0.2)
            }
            Image(systemName: lit ? "flame.fill" : "flame")
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(lit ? brand.accent : brand.secondaryText.opacity(0.6))
        }
        .frame(width: size * 1.5, height: size * 1.5)
    }
}

struct SparkIcon: View {
    @Environment(\.colorScheme) private var scheme
    let found: Bool
    var size: CGFloat = 16

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        Image(systemName: found ? "sparkle" : "circle.dotted")
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(found ? brand.accent : brand.secondaryText.opacity(0.6))
    }
}

/// A thin bar that fills with progress.
struct ProgressBar: View {
    @Environment(\.colorScheme) private var scheme
    let fraction: Double
    var width: CGFloat = 70

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        Capsule().fill(brand.secondaryText.opacity(0.25))
            .frame(width: width, height: 6)
            .overlay(alignment: .leading) {
                Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFD27A), brand.accent], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(fraction > 0 ? 6 : 0, width * min(1, max(0, fraction))), height: 6)
            }
            .accessibilityHidden(true)
    }
}

/// A medal in its own metal. The symbol changes with the medal too, so it never relies on colour alone.
struct MedalIcon: View {
    let medal: Medal
    var size: CGFloat = 18

    var body: some View {
        Image(systemName: medal == .amber ? "medal.star.fill" : "medal.fill")
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(color)
            .accessibilityHidden(true)
    }

    private var color: Color {
        switch medal {
        case .none: return .clear
        case .bronze: return Color(hex: 0xB9713A)
        case .silver: return Color(hex: 0x9AA4AE)
        case .gold: return Color(hex: 0xE2B01C)
        case .amber: return Color(hex: 0xF07F1B)
        }
    }
}
