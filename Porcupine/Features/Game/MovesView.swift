import SwiftUI

/// Everything Pico can do, on one card. Shown before the first level and from the pause menu.
struct MovesView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let close: () -> Void

    private var moves: [(icon: String, name: L, hint: L)] {
        // In one-touch mode Pico runs by himself, so the moves that need the stick are left out.
        if app.prefs.controls.oneTouch {
            return [("arrow.left.and.right", .moveRun, .oneTouchHint),
                    ("arrow.up", .moveJump, .moveJumpHint),
                    ("arrow.up.left.and.arrow.down.right", .moveClimb, .moveClimbHint),
                    ("circle.dashed", .moveRing, .moveRingHint),
                    ("rays", .moveQuill, .moveQuillHint)]
        }
        return [("arrow.left.and.right", .moveRun, .moveRunHint),
                ("arrow.up", .moveJump, .moveJumpHint),
                ("arrow.down.right.circle", .moveRoll, .moveRollHint),
                ("bolt.fill", .moveDash, .moveDashHint),
                ("arrow.up.left.and.arrow.down.right", .moveClimb, .moveClimbHint),
                    ("circle.dashed", .moveRing, .moveRingHint),
                ("rays", .moveQuill, .moveQuillHint)]
    }

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            Panel {
                VStack(spacing: 10) {
                    Text(verbatim: app.t(.howToPlay))
                        .font(.system(.title2, design: .rounded).weight(.heavy))
                        .foregroundStyle(brand.text)
                        .accessibilityAddTraits(.isHeader)
                    // Only scrolls where the card would not fit, as on a small phone with large type.
                    ViewThatFits(in: .vertical) {
                        grid(brand)
                        ScrollView { grid(brand) }
                    }
                    BigButton(title: app.t(.gotIt), icon: "checkmark", kind: .primary, identifier: "moves.close") { close() }
                        .frame(width: 260)
                }
                .frame(maxWidth: 620)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .largeScreen()
        }
        .accessibilityAddTraits(.isModal)
    }

    private func grid(_ brand: Brand) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .topLeading), GridItem(.flexible(), alignment: .topLeading)],
                  alignment: .leading, spacing: 10) {
            ForEach(moves, id: \.name) { move in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: move.icon)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(brand.onPrimary)
                        .frame(width: 34, height: 34)
                        .background(brand.primaryFace, in: Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: app.t(move.name))
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(brand.text)
                        Text(verbatim: app.t(move.hint))
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(brand.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
