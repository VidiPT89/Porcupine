import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var app = app
        ZStack {
            switch app.route {
            case .splash:
                SplashView().transition(.opacity)
            case .home:
                HomeView().transition(.opacity)
            case .map:
                MapView().transition(.opacity)
            case .modes:
                ModesView().transition(.opacity)
            case .collection:
                CollectionView().transition(.opacity)
            case .records:
                RecordsView().transition(.opacity)
            case .game(let mode):
                GameView(mode: mode).id(mode).transition(.opacity)
            }
        }
        .fullScreenCover(isPresented: $app.showSettings) {
            SettingsView()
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
