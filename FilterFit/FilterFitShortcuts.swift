import AppIntents
import Foundation

// MARK: - Intents
//
// These used to be three stubs that set `openAppWhenRun` and returned an empty
// result, so every phrase just launched the app. The lookup and the service log
// now run headlessly and return values, which is what lets Siri and Spotlight
// answer a fitment question without the app coming to the foreground.
//
// Intents run outside the app's process, so each builds its own `AppModel`.
// That reads the same persisted garage and service profiles the app uses. The
// consequence worth knowing: a write made here lands in UserDefaults but a
// foreground app instance won't observe it until it next loads. Moving the
// stores behind a shared observable container would fix that, and is the
// natural follow-up if intent writes become common.

// MARK: Look up a filter

struct LookupFilterIntent: AppIntent {
    static let title: LocalizedStringResource = "Look Up Filter"
    static let description = IntentDescription(
        "Find the filter that fits a vehicle in your garage.",
        categoryName: "Lookup",
        searchKeywords: ["filter", "oil", "cabin", "air", "part number", "fitment"]
    )

    /// No app launch: the whole point is answering in place.
    static let openAppWhenRun = false

    @Parameter(title: "Vehicle")
    var vehicle: VehicleEntity

    @Parameter(title: "Filter Type", default: .oilFilter)
    var category: FilterCategoryAppEnum

    static var parameterSummary: some ParameterSummary {
        Summary("Find the \(\.$category) for \(\.$vehicle)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<FilterRecommendationEntity> & ProvidesDialog {
        let model = AppModel()
        let recommendations = model.filterRecommendations(for: vehicle.spec, category: category.category)

        // Prefer a result that actually names a part, and among those the most
        // confident. A card that defers to a brand finder is a worse answer to
        // speak aloud than one with a number on it.
        let best = recommendations
            .filter { $0.filterModel != nil }
            .min { rank($0.confidence) < rank($1.confidence) }
            ?? recommendations.first

        guard let best else {
            throw AppIntentError.Unrecoverable.entityNotFound
        }

        let entity = FilterRecommendationEntity(best)
        model.recordLookup(
            vehicle: vehicle.spec,
            category: category.category,
            resultCount: recommendations.count
        )

        return .result(
            value: entity,
            dialog: IntentDialog("\(vehicle.year) \(vehicle.make) \(vehicle.model): \(entity.spokenSummary)")
        )
    }

    private func rank(_ confidence: FitConfidence) -> Int {
        switch confidence {
        case .exact:  return 0
        case .likely: return 1
        case .verify: return 2
        }
    }
}

// MARK: Log an oil change

struct LogOilChangeIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Oil Change"
    static let description = IntentDescription(
        "Record an oil change against a vehicle in your garage.",
        categoryName: "Service"
    )

    static let openAppWhenRun = false

    @Parameter(title: "Vehicle")
    var vehicle: VehicleEntity

    @Parameter(title: "Odometer Reading")
    var mileage: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Log an oil change for \(\.$vehicle) at \(\.$mileage)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let model = AppModel()
        let unit = model.distanceUnit
        let kilometres = unit.toKilometres(mileage)
        var profile = model.serviceProfile(for: vehicle.spec)
        profile.currentKilometres = max(kilometres, profile.currentKilometres)
        profile.lastOilChangeKilometres = kilometres
        profile.lastOilChangeDate = Date()
        model.updateServiceProfile(profile, for: vehicle.spec)
        model.refreshReminders()

        let plan = model.servicePlan(for: vehicle.spec)
        return .result(
            dialog: IntentDialog(
                "Logged at \(unit.label(kilometres: kilometres)). Next change due around \(unit.label(miles: plan.nextDueMileage))."
            )
        )
    }
}

// MARK: Service status

struct ServiceDueIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Service Status"
    static let description = IntentDescription(
        "Ask how long until a vehicle is due for its next oil change.",
        categoryName: "Service"
    )

    static let openAppWhenRun = false

    @Parameter(title: "Vehicle")
    var vehicle: VehicleEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Check service status for \(\.$vehicle)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let model = AppModel()
        let plan = model.servicePlan(for: vehicle.spec)
        let phrase = plan.milesRemaining == 0
            ? "is due now"
            : "has about \(model.distanceUnit.label(miles: plan.milesRemaining)) left"
        return .result(
            dialog: IntentDialog("\(vehicle.year) \(vehicle.make) \(vehicle.model) \(phrase) — \(plan.urgencyLabel).")
        )
    }
}

// MARK: App launchers

struct OpenFilterFitIntent: AppIntent {
    static let title: LocalizedStringResource = "Open FilterFit"
    static let description = IntentDescription("Open FilterFit to your garage and saved parts.")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct ScanPartIntent: AppIntent {
    static let title: LocalizedStringResource = "Scan Part"
    static let description = IntentDescription("Open FilterFit to scan or verify a part number.")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}

// MARK: Shortcuts

struct FilterFitShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LookupFilterIntent(),
            // A phrase may reference at most one intent parameter, and every
            // phrase in a shortcut must reference the same one. Vehicle is the
            // better choice than category: it is the part people actually say.
            phrases: [
                "What filter does my car take in \(.applicationName)",
                "Look up a filter in \(.applicationName)",
                "What filter fits my \(\.$vehicle) in \(.applicationName)",
                "Find a filter for \(\.$vehicle) in \(.applicationName)"
            ],
            shortTitle: "Look Up Filter",
            systemImageName: "magnifyingglass.circle.fill"
        )

        AppShortcut(
            intent: ServiceDueIntent(),
            phrases: [
                "When is my oil change due in \(.applicationName)",
                "Check service status in \(.applicationName)"
            ],
            shortTitle: "Service Status",
            systemImageName: "gauge.medium"
        )

        AppShortcut(
            intent: LogOilChangeIntent(),
            phrases: [
                "Log oil change in \(.applicationName)",
                "Record service in \(.applicationName)"
            ],
            shortTitle: "Log Oil",
            systemImageName: "drop.fill"
        )

        AppShortcut(
            intent: ScanPartIntent(),
            phrases: [
                "Scan a part in \(.applicationName)",
                "Check a filter in \(.applicationName)"
            ],
            shortTitle: "Scan Part",
            systemImageName: "barcode.viewfinder"
        )

        AppShortcut(
            intent: OpenFilterFitIntent(),
            phrases: [
                "Open \(.applicationName)",
                "Show my \(.applicationName) garage"
            ],
            shortTitle: "Open Garage",
            systemImageName: "car.2.fill"
        )
    }
}
