import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @State private var confirmErase = false

    private var inGame: Bool {
        if case .game = app.route { return true }
        return false
    }
    @State private var showPrivacy = false
    @State private var erasedNote = false
    @State private var previewInput = InputController()

    var body: some View {
        @Bindable var app = app
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            brand.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Text(verbatim: app.t(.settings))
                        .font(.system(.title, design: .rounded).weight(.heavy))
                        .foregroundStyle(brand.text)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    IconButton(icon: "xmark", label: app.t(.close), identifier: "settings.close", back: true) { app.showSettings = false }
                }
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .padding(.bottom, 8)

                ScrollView {
                    VStack(spacing: 14) {
                        section(app.t(.language), brand) {
                            Picker(app.t(.language), selection: $app.prefs.language) {
                                Text(verbatim: "Português (PT-PT)").tag(Language.pt)
                                Text(verbatim: "English (EN)").tag(Language.en)
                            }
                            .pickerStyle(.segmented)
                            .accessibilityIdentifier("settings.language")
                        }
                        section(app.t(.appearance), brand) {
                            Picker(app.t(.appearance), selection: $app.prefs.appearance) {
                                Text(verbatim: app.t(.light)).tag(Appearance.light)
                                Text(verbatim: app.t(.dark)).tag(Appearance.dark)
                                Text(verbatim: app.t(.system)).tag(Appearance.system)
                            }
                            .pickerStyle(.segmented)
                            .accessibilityIdentifier("settings.appearance")
                        }
                        section(app.t(.sound), brand) {
                            slider(app.t(.music), $app.prefs.musicVolume, 0...1, brand)
                            slider(app.t(.effects), $app.prefs.effectsVolume, 0...1, brand)
                            toggle(app.t(.haptics), $app.prefs.haptics, brand)
                        }
                        section(app.t(.controls), brand) {
                            preview(brand)
                            slider(app.t(.controlSize), $app.prefs.controls.scale, 0.8...1.4, brand)
                            slider(app.t(.controlOpacity), $app.prefs.controls.opacity, 0.2...1, brand)
                            slider(app.t(.controlInsetX), $app.prefs.controls.insetX, 0...80, brand)
                            slider(app.t(.controlInsetY), $app.prefs.controls.insetY, 0...80, brand)
                            toggle(app.t(.leftHanded), $app.prefs.controls.leftHanded, brand)
                            toggle(app.t(.oneTouch), $app.prefs.controls.oneTouch, brand, hint: app.t(.oneTouchHint))
                        }
                        section(app.t(.game), brand) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(verbatim: app.t(.speed)).font(.system(.body, design: .rounded)).foregroundStyle(brand.text)
                                Picker(app.t(.speed), selection: $app.prefs.gameSpeed) {
                                    Text(verbatim: "100%").tag(1.0)
                                    Text(verbatim: "85%").tag(0.85)
                                    Text(verbatim: "70%").tag(0.7)
                                }
                                .pickerStyle(.segmented)
                                Text(verbatim: app.t(.speedHint)).font(.system(.caption, design: .rounded)).foregroundStyle(brand.secondaryText)
                            }
                            toggle(app.t(.invincible), $app.prefs.invincible, brand, hint: app.t(.invincibleHint))
                            toggle(app.t(.easyJumps), $app.prefs.easyJumps, brand, hint: app.t(.easyJumpsHint))
                            toggle(app.t(.showTimer), $app.prefs.showTimer, brand)
                        }
                        // Erasing in the middle of a run would leave that run to be saved over an empty file.
                        if !inGame {
                            section(app.t(.data), brand) {
                                Button(role: .destructive) {
                                    app.click()
                                    confirmErase = true
                                } label: {
                                    HStack {
                                        Image(systemName: "trash.fill")
                                        Text(verbatim: erasedNote ? app.t(.erased) : app.t(.eraseProgress))
                                        Spacer()
                                    }
                                    .font(.system(.body, design: .rounded).weight(.semibold))
                                    .contentShape(Rectangle())
                                }
                                .accessibilityIdentifier("settings.erase")
                            }
                        }
                        section(app.t(.about), brand) {
                            HStack {
                                Text(verbatim: app.t(.version)).foregroundStyle(brand.secondaryText)
                                Spacer()
                                Text(verbatim: versionText).foregroundStyle(brand.text)
                            }
                            .font(.system(.body, design: .rounded))
                            Text(verbatim: "Developed by David Arsénio Martins")
                                .font(.system(.body, design: .rounded).weight(.semibold))
                                .foregroundStyle(brand.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            link("https://ividi.dev/", brand)
                            link("https://github.com/VidiPT89/", brand)
                            Button {
                                app.click()
                                showPrivacy = true
                            } label: {
                                HStack {
                                    Text(verbatim: app.t(.privacy))
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }
                                .font(.system(.body, design: .rounded).weight(.semibold))
                                .foregroundStyle(brand.primary)
                                .contentShape(Rectangle())
                            }
                            .accessibilityIdentifier("settings.privacy")
                        }
                    }
                    .frame(maxWidth: 640)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
        }
        .tint(brand.primary)
        .confirmationDialog(app.t(.eraseTitle), isPresented: $confirmErase, titleVisibility: .visible) {
            Button(app.t(.erase), role: .destructive) {
                app.eraseProgress()
                erasedNote = true
            }
            Button(app.t(.cancel), role: .cancel) {}
        } message: {
            Text(verbatim: app.t(.eraseMessage))
        }
        .sheet(isPresented: $showPrivacy) {
            ZStack {
                brand.background.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(verbatim: app.t(.privacy))
                            .font(.system(.title2, design: .rounded).weight(.heavy))
                            .foregroundStyle(brand.text)
                        Spacer()
                        IconButton(icon: "xmark", label: app.t(.close), identifier: "privacy.close", back: true) { showPrivacy = false }
                    }
                    ScrollView {
                        Text(verbatim: app.t(.privacyBody))
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(brand.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(24)
            }
            .preferredColorScheme(app.colorScheme)
        }
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func section<Content: View>(_ title: String, _ brand: Brand, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: title)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(brand.secondaryText)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(brand.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(brand.outline, lineWidth: 1))
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, _ brand: Brand) -> some View {
        HStack(spacing: 12) {
            Text(verbatim: title)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(brand.text)
                .frame(minWidth: 150, alignment: .leading)
            Slider(value: value, in: range)
                .accessibilityLabel(Text(verbatim: title))
        }
    }

    private func toggle(_ title: String, _ value: Binding<Bool>, _ brand: Brand, hint: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: value) {
                Text(verbatim: title).font(.system(.body, design: .rounded)).foregroundStyle(brand.text)
            }
            if let hint {
                Text(verbatim: hint).font(.system(.caption, design: .rounded)).foregroundStyle(brand.secondaryText)
            }
        }
    }

    private func link(_ address: String, _ brand: Brand) -> some View {
        Link(destination: URL(string: address)!) {
            HStack {
                Text(verbatim: address)
                Spacer()
                Image(systemName: "arrow.up.right")
            }
            .font(.system(.body, design: .rounded).weight(.semibold))
            .foregroundStyle(brand.primary)
            .contentShape(Rectangle())
        }
    }

    /// A small screen showing where the buttons will sit, updated as the sliders move.
    private func preview(_ brand: Brand) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: app.t(.preview)).font(.system(.caption, design: .rounded)).foregroundStyle(brand.secondaryText)
            TouchControlsView(input: previewInput, brand: brand, preview: true)
                .frame(width: 780, height: 360)
                .scaleEffect(0.42, anchor: .topLeading)
                .frame(width: 780 * 0.42, height: 360 * 0.42, alignment: .topLeading)
                .background(LinearGradient(colors: [Color(hex: 0x9CCFD8), Color(hex: 0x5FA05A)], startPoint: .top, endPoint: .bottom))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(brand.outline, lineWidth: 1))
                .accessibilityHidden(true)
                .onAppear { previewInput.settings = app.prefs.controls }
                .onChange(of: app.prefs.controls) { _, new in previewInput.settings = new }
        }
    }
}
