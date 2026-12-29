import SwiftUI

@main
struct PorcupineApp: App {
    // Lives here, not in a view, so there is one state for the whole app.
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
    }
}
