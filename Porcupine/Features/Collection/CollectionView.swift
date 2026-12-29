import SwiftUI
import SpriteKit

/// Pico trotting on the spot, to show how the selected scarf, trail and quills look.
final class PicoPreviewScene: SKScene {
    private let pico = PicoNode()
    private let trail = TrailNode()
    private var last: TimeInterval?
    var cosmetics = PicoCosmetics()

    override init() {
        super.init(size: CGSize(width: 220, height: 220))
        scaleMode = .aspectFit
        anchorPoint = CGPoint(x: 0.5, y: 0.3)
        backgroundColor = .clear
        pico.setScale(2.6)
        addChild(trail)
        addChild(pico)
    }

    required init?(coder: NSCoder) { nil }

    override func update(_ currentTime: TimeInterval) {
        let dt = CGFloat(min(0.1, currentTime - (last ?? currentTime)))
        last = currentTime
        var pose = PicoPose()
        pose.groundSpeed = 250
        pose.velocity = CGVector(dx: 250, dy: 0)
        pose.cosmetics = cosmetics
        pico.update(pose, dt: dt)
        trail.color = cosmetics.trail
    }
}

struct CollectionView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @State private var preview = PicoPreviewScene()

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        let trail = Collection.trails[min(max(0, app.save.trail), Collection.trails.count - 1)]
        ZStack {
            brand.background.ignoresSafeArea()
            VStack(spacing: 10) {
                ScreenHeader(title: app.t(.collection), identifier: "collection.back") { EmptyView() }
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 8) {
                        SpriteView(scene: preview, options: [.allowsTransparency])
                            .frame(width: 190, height: 190)
                            .accessibilityHidden(true)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(hex: trail.colour))
                            .frame(width: 120, height: 6)
                            .accessibilityHidden(true)
                        Text(verbatim: app.t(trail.name))
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(brand.secondaryText)
                    }
                    .padding(10)
                    .background(brand.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 14) {
                            section(app.t(.scarves), Collection.scarves, .scarf, app.save.scarf, brand)
                            section(app.t(.trails), Collection.trails, .trail, app.save.trail, brand)
                            section(app.t(.quillStyles), Collection.quills, .quills, app.save.quillStyle, brand)
                        }
                        .padding(.bottom, 12)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
        }
        .onAppear {
            preview.cosmetics = app.cosmetics
            AudioEngine.shared.playMusic(.menu)
        }
    }

    private func section(_ title: String, _ items: [CollectionItem], _ kind: AppModel.Cosmetic, _ selected: Int,
                         _ brand: Brand) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(brand.text)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                ForEach(items.indices, id: \.self) { i in
                    item(items[i], index: i, kind: kind, selected: i == selected, brand: brand)
                }
            }
        }
    }

    private func item(_ item: CollectionItem, index: Int, kind: AppModel.Cosmetic, selected: Bool, brand: Brand) -> some View {
        let open = item.requirement.isMet(app.save)
        let state = selected ? app.t(.selected) : open ? app.t(.select) : item.requirement.text(app.language)
        return Button {
            guard open else { return }
            app.click()
            app.choose(kind, index)
            preview.cosmetics = app.cosmetics
        } label: {
            HStack(spacing: 9) {
                ZStack {
                    if kind == .quills {
                        Image(systemName: ["line.diagonal", "arrow.turn.up.right", "arrow.triangle.branch", "minus", "arrow.up.right", "leaf.fill"][index % 6])
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(open ? brand.text : brand.secondaryText.opacity(0.5))
                    } else {
                        Circle().fill(Color(hex: item.colour).opacity(open ? 1 : 0.3))
                        Circle().strokeBorder(brand.outline, lineWidth: 1.5)
                    }
                    if !open {
                        Image(systemName: "lock.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(brand.secondaryText)
                    }
                }
                .frame(width: 30, height: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: app.t(item.name))
                        .font(.system(.footnote, design: .rounded).weight(.bold))
                        .foregroundStyle(open ? brand.text : brand.secondaryText)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verbatim: state)
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(selected ? brand.primary : brand.secondaryText)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 56)
            .background(brand.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(selected ? brand.primary : brand.outline, lineWidth: selected ? 2.5 : 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(app.t(item.name)). \(state)"))
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("collection.\(kind).\(index)")
    }
}
