import SwiftUI
import FirebaseCore

@main
struct FilterFitApp: App {
    @State private var appModel = AppModel()

    init() {
        // Configure Firebase first, before anything that may rely on it.
        // Requires GoogleService-Info.plist to be a member of the app target.
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appModel)
        }
    }
}
