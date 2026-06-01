import SwiftUI

@main
struct DrinkDetectorApp: App {
    @StateObject private var model = DrinkDetectorModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
        }
    }
}
