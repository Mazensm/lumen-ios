import SwiftUI

@main
struct LumenApp: App {
    @StateObject private var model = AssistModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .task { await model.start() }
        }
    }
}
