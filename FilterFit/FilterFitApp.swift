import SwiftUI
import FirebaseCore

@main
struct FilterFitApp: App {
    @State private var appModel = AppModel()

    init() {
        // Configure Firebase first, before anything that may rely on it.
        // GoogleService-Info.plist is kept out of git, so a fresh clone or a
        // CI test run has none; FirebaseApp.configure() would then crash the
        // app at launch. Skip it instead, as FirebaseBootstrap does.
        if FirebaseApp.app() == nil,
           Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appModel)
        }
    }
}
