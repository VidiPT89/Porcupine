import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var app = app
        ZStack {
            switch app.route {
            case .splash:
                SplashView().largeScreen().transition(.opacity)
            case .home:
                HomeView().largeScreen().transition(.screen)
            case .map:
                MapView().largeScreen().transition(.screen)
            case .modes:
                ModesView().largeScreen().transition(.screen)
            case .collection:
                CollectionView().largeScreen().transition(.screen)
            case .records:
                RecordsView().largeScreen().transition(.screen)
            case .story(let id):
                StoryView(id: id).id(id).transition(.opacity)
            case .game(let mode):
                GameView(mode: mode).id(mode).transition(.opacity)
            }
        }
        .overlay(alignment: .top) {
            if app.saveFailed {
                Label { Text(verbatim: app.t(.saveFailed)) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Color(hex: 0xA93232), in: Capsule())
                    .padding(.top, 6)
                    .accessibilityIdentifier("save.failed")
            }
        }
        .fullScreenCover(isPresented: $app.showSettings) {
            SettingsView()
                .largeScreen()
                .environment(app)
                .preferredColorScheme(app.colorScheme)
                .environment(\.locale, app.locale)
        }
        .preferredColorScheme(app.colorScheme)
        .environment(\.locale, app.locale)
        .animation(.easeInOut(duration: 0.3), value: app.prefs.appearance)
        .onAppear { app.startSound() }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                AudioEngine.shared.resume()
            case .background:
                app.persist()
                AudioEngine.shared.suspend()
            default:
                break
            }
        }
    }
}

extension AnyTransition {
    /// Menus arrive by settling into place and leave by fading back.
    static var screen: AnyTransition {
        .asymmetric(insertion: .opacity.combined(with: .scale(scale: 1.04)), removal: .opacity.combined(with: .scale(scale: 0.97)))
    }
}
