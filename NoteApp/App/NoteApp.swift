import SwiftData
import SwiftUI

@main
struct NoteApp: App {
    @State private var services = AppServices.live

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(services)
        }
        .modelContainer(services.modelContainer)
    }
}
