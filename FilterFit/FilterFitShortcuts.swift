import AppIntents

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

struct LogOilChangeIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Oil Change"
    static let description = IntentDescription("Open FilterFit to quickly log an oil change.")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct FilterFitShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenFilterFitIntent(),
            phrases: [
                "Open \(.applicationName)",
                "Show my \(.applicationName) garage"
            ],
            shortTitle: "Open Garage",
            systemImageName: "car.2.fill"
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
            intent: LogOilChangeIntent(),
            phrases: [
                "Log oil change in \(.applicationName)",
                "Record service in \(.applicationName)"
            ],
            shortTitle: "Log Oil",
            systemImageName: "drop.fill"
        )
    }
}
