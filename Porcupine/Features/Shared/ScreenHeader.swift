import SwiftUI

/// Back button and title, shared by the screens that open from the home screen.
struct ScreenHeader<Trailing: View>: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let title: String
    let identifier: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        HStack(spacing: 12) {
            IconButton(icon: "chevron.left", label: app.t(.back), identifier: identifier, back: true) { app.go(.home) }
            Text(verbatim: title)
                .font(.system(.title, design: .rounded).weight(.heavy))
                .foregroundStyle(brand.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            trailing
        }
    }
}

/// A titled card with rounded corners.
struct Card<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    var icon: String?
    @ViewBuilder var content: Content

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).foregroundStyle(brand.primary).accessibilityHidden(true) }
                Text(verbatim: title)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(brand.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(brand.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(brand.outline, lineWidth: 1.5))
    }
}
