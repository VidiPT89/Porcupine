import SwiftUI

@main
struct PorcupineApp: App {
    var body: some Scene {
        WindowGroup {
            GameView(level: TrainingRoom.make())
        }
    }
}
