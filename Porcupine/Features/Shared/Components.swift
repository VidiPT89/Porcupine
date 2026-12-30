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

struct BigButton: View {
    enum Kind { case primary, secondary }

    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let title: String
    var icon: String?
    var kind = Kind.secondary
    var identifier: String?
    let action: () -> Void

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        Button {
            app.click()
            action()
        } label: {
            HStack(spacing: 10) {
                if let icon { Image(systemName: icon).font(.system(.title3, design: .rounded).weight(.bold)) }
                Text(verbatim: title)
                    .font(.system(kind == .primary ? .title2 : .title3, design: .rounded).weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .foregroundStyle(kind == .primary ? brand.onPrimary : brand.text)
            .padding(.horizontal, 22)
            .padding(.vertical, kind == .primary ? 16 : 12)
            .frame(maxWidth: .infinity)
            .background(kind == .primary ? brand.primary : brand.surface.opacity(0.92), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(kind == .primary ? brand.accent.opacity(0.7) : brand.outline, lineWidth: 1.5))
            .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier(identifier ?? title)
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
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(brand.text)
                .frame(width: 48, height: 48)
                .background(brand.surface.opacity(0.9), in: Circle())
                .overlay(Circle().strokeBorder(brand.outline, lineWidth: 1.5))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityIdentifier(identifier ?? label)
    }
}

struct Panel<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder var content: Content

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        content
            .padding(18)
            .background(brand.surface.opacity(0.96), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(brand.outline, lineWidth: 1.5))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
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

extension View {
    /// The brand colours for the scheme in use.
    func brand(_ scheme: ColorScheme) -> Brand { Brand(dark: scheme == .dark) }
}
