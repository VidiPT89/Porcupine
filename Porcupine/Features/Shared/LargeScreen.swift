import SwiftUI

/// The screens are drawn for a phone on its side. On an iPad they are laid out in a smaller space
/// and enlarged to fill it, so buttons and text keep their weight on the bigger display.
enum LargeScreen {
    static let factor: CGFloat = 1.45
    /// The smallest space a screen is ever laid out in; a small window is enlarged less, or not at all.
    static let least = CGSize(width: 660, height: 380)

    static func factor(for size: CGSize) -> CGFloat {
        max(1, min(factor, size.width / least.width, size.height / least.height))
    }
}

private struct LargeScreenLayout: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical

    func body(content: Content) -> some View {
        if horizontal == .regular && vertical == .regular {
            GeometryReader { geo in
                let factor = LargeScreen.factor(for: geo.size)
                content
                    .frame(width: geo.size.width / factor, height: geo.size.height / factor)
                    .scaleEffect(factor)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
        } else {
            content
        }
    }
}

extension View {
    /// A menu screen or a card over the game, enlarged on an iPad.
    func largeScreen() -> some View { modifier(LargeScreenLayout()) }
}
