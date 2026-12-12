import Foundation
import Observation

/// Tells people when a newer FilterFit is on the App Store.
///
/// The check asks Apple's public lookup service about this app's bundle ID. The
/// request carries no personal data: the bundle ID, plus the standard user agent
/// every URLSession request sends. Automatic checks run at most once a day, offer
/// each version once, and stay silent on failure. Settings runs a manual check,
/// which always reports its result.
@MainActor
@Observable
final class UpdateChecker {
    static let shared = UpdateChecker()

    /// The outcome of the last manual check, shown beside "Check for Updates".
    enum Status: Equatable {
        case idle
        case checking
        case upToDate
        case available(UpdateRelease)
        case notListed
        case failed
    }

    private(set) var status: Status = .idle

    /// A newer version to offer in an alert. Only automatic checks set it.
    private(set) var prompt: UpdateRelease?

    private static let lastCheckKey = "updateLastCheckedAt"
    private static let postponedKey = "updateDismissedVersion"
    private static let interval: TimeInterval = 24 * 60 * 60

    /// Runs at launch. Does nothing if a check succeeded in the last day, or if
    /// the person already postponed this version.
    func checkIfDue() async {
        if let last = UserDefaults.standard.object(forKey: Self.lastCheckKey) as? Date,
           Date().timeIntervalSince(last) < Self.interval {
            return
        }
        guard case .release(let release) = await lookUp() else { return }
        guard UpdateVersion.isNewer(release.version, than: Self.installedVersion),
              UserDefaults.standard.string(forKey: Self.postponedKey) != release.version
        else { return }
        prompt = release
    }

    /// Runs from Settings. Ignores the daily limit and always reports a result.
    func checkNow() async {
        status = .checking
        switch await lookUp() {
        case .release(let release):
            status = UpdateVersion.isNewer(release.version, than: Self.installedVersion)
                ? .available(release)
                : .upToDate
        case .notListed:
            status = .notListed
        case .failed:
            status = .failed
        }
    }

    /// Closes the alert for now. The version is offered again on a later launch.
    func clearPrompt() {
        prompt = nil
    }

    /// Closes the alert and remembers the version, so it is not offered again.
    /// A newer version prompts again.
    func postponePrompt() {
        if let prompt {
            UserDefaults.standard.set(prompt.version, forKey: Self.postponedKey)
        }
        prompt = nil
    }

    /// The text beside "Check for Updates" in Settings.
    var statusText: String {
        switch status {
        case .idle:
            return ""
        case .checking:
            return "Checking…"
        case .upToDate:
            return "Up to date"
        case .available(let release):
            return "Version \(release.version) available"
        case .notListed:
            return "Not on the App Store yet"
        case .failed:
            return "Couldn't check. Try again later."
        }
    }

    private static var installedVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    private enum Lookup {
        case release(UpdateRelease)
        case notListed
        case failed
    }

    /// One request to the lookup service. Any answer, including "not listed",
    /// counts as a successful check for the daily limit. A network failure does not.
    private func lookUp() async -> Lookup {
        var components = URLComponents(url: ExternalLinks.appStoreLookup, resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "bundleId", value: Bundle.main.bundleIdentifier)]
        guard let url = components?.url else { return .failed }

        do {
            let (data, _) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 15))
            UserDefaults.standard.set(Date(), forKey: Self.lastCheckKey)
            guard let release = UpdateVersion.release(from: data) else { return .notListed }
            return .release(release)
        } catch {
            return .failed
        }
    }
}

/// A newer version on the App Store.
struct UpdateRelease: Equatable, Sendable {
    let version: String
    let url: URL
}

/// Version comparison and lookup parsing, kept free of UI state so it can be tested.
enum UpdateVersion {
    /// True when `candidate` is a higher dotted version than `installed`. Missing
    /// parts count as zero, so "2.0" is the same as "2.0.0".
    static func isNewer(_ candidate: String, than installed: String) -> Bool {
        let candidateParts = parts(of: candidate)
        let installedParts = parts(of: installed)
        for index in 0..<max(candidateParts.count, installedParts.count) {
            let a = index < candidateParts.count ? candidateParts[index] : 0
            let b = index < installedParts.count ? installedParts[index] : 0
            if a != b { return a > b }
        }
        return false
    }

    /// The release in an iTunes lookup response, or nil when the app is not listed.
    static func release(from data: Data) -> UpdateRelease? {
        guard let response = try? JSONDecoder().decode(LookupResponse.self, from: data),
              let entry = response.results.first
        else { return nil }
        return UpdateRelease(version: entry.version, url: entry.trackViewUrl)
    }

    private static func parts(of version: String) -> [Int] {
        version.split(separator: ".").map { Int($0.filter(\.isNumber)) ?? 0 }
    }

    private struct LookupResponse: Decodable {
        let results: [Entry]

        struct Entry: Decodable {
            let version: String
            let trackViewUrl: URL
        }
    }
}
