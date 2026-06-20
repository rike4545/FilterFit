import Foundation
import FirebaseAnalytics
import FirebaseCore
import UIKit

final class FirebaseAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        configureFirebaseIfNeeded()
        return true
    }

    private func configureFirebaseIfNeeded() {
        guard FirebaseApp.app() == nil else { return }

        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            print("Firebase setup skipped: GoogleService-Info.plist was not found in the app bundle.")
            return
        }

        FirebaseApp.configure()
        Analytics.setAnalyticsCollectionEnabled(true)
        print("Firebase configured for bundle ID: \(Bundle.main.bundleIdentifier ?? "unknown")")
    }
}
