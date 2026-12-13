import Foundation
import SwiftUI

/// Model Data: NHTSA records for the selected vehicle's model year. The counts, the
/// severity tiers and the recall flags come from NHTSA. The weights and evidence bands
/// are FilterFit's own, and the Method section says so.
struct ModelDataTabView: View {
    @Environment(AppModel.self) private var model

    @State private var loadState: ModelDataLoadState = .idle
    @State private var reloadCount = 0
    @State private var vinText = ""
    @State private var assembly: AssemblyState = .idle
    @State private var showAllSystems = false

    private var vehicle: VehicleSpec? {
        model.selectedVehicle ?? model.garage.vehicles.first
    }

    /// Changes with the vehicle and the retry count, so `.task` runs again when either does.
    private var loadKey: String {
        guard let vehicle else { return "none" }
        return "\(vehicle.year)|\(vehicle.make)|\(vehicle.model)|\(reloadCount)"
    }

    private var loaded: ModelDataRecords? {
        if case .loaded(let data) = loadState { return data }
        return nil
    }

    private var summary: ComplaintSummary? {
        loaded.map { ComplaintSummary($0.complaints) }
    }

    private var exposure: RecallExposure? {
        loaded.map { RecallExposure($0.recalls) }
    }

    private var allSystems: [SystemTally] {
        loaded.map { ComplaintSystems.tally($0.complaints) } ?? []
    }

    private var visibleSystems: [SystemTally] {
        showAllSystems ? allSystems : Array(allSystems.prefix(10))
    }

    private var isLookingUpAssembly: Bool {
        if case .loading = assembly { return true }
        return false
    }

    var body: some View {
        NavigationStack {
            List {
                if let vehicle {
                    vehicleHeader(vehicle)
                    evidenceSection
                    if loaded != nil {
                        systemsSection
                        recallsSection
                    }
                    assemblySection(vehicle)
                    methodSection(vehicle)
                } else {
                    emptySection
                }
            }
            .pinnedBanner(screen: vehicle == nil ? "Model Data (empty)" : "Model Data")
            .trackScreen("Model Data")
            .navigationTitle("Model Data")
            .navigationBarTitleDisplayMode(.inline)
            .task(id: loadKey) {
                await loadRecords()
            }
        }
    }

    // MARK: Sections

    private func vehicleHeader(_ vehicle: VehicleSpec) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text("Model data for \(vehicle.displayName)")
                    .font(.dyslexic(.headline))
                Text("Counts and recall flags from NHTSA for this model year. They are not failure rates.")
                    .font(.dyslexic(.subheadline))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    private var evidenceSection: some View {
        Section {
            if let summary {
                ModelDataRow(title: Text("Complaints on file"), value: summary.total.formatted())
                ModelDataRow(title: Text("Severity-weighted total"), value: summary.weightedTotal.formatted())
                ModelDataRow(
                    title: Text("Average severity (1 to 5)"),
                    value: summary.averageSeverity.formatted(.number.precision(.fractionLength(1)))
                )
                ModelDataRow(title: Text("Evidence level"), value: summary.evidence.title)
                ModelDataRow(title: Text("Death reported"), value: summary.deathCount.formatted())
                ModelDataRow(title: Text("Injury reported"), value: summary.injuryCount.formatted())
                ModelDataRow(title: Text("Crash or fire"), value: summary.crashOrFireCount.formatted())
                ModelDataRow(title: Text("Other complaints"), value: summary.otherCount.formatted())
            } else {
                statusView
            }
        } header: {
            Text("Evidence")
        }
    }

    private var systemsSection: some View {
        Section {
            if allSystems.isEmpty {
                Text("No complaints name a system for this model year.")
                    .font(.dyslexic(.body))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(visibleSystems) { tally in
                    systemRow(tally)
                }
                if allSystems.count > 10 {
                    Button(showAllSystems ? "Show fewer" : "Show all") {
                        showAllSystems.toggle()
                    }
                }
            }
        } header: {
            Text("Complaints by system")
        } footer: {
            Text("Each complaint counts once in every system it names.")
        }
    }

    private var recallsSection: some View {
        Section {
            if let exposure {
                ModelDataRow(title: Text("Campaigns"), value: exposure.count.formatted())
                ModelDataRow(title: Text("Do not drive"), value: exposure.doNotDriveCount.formatted())
                ModelDataRow(title: Text("Park outside"), value: exposure.parkOutsideCount.formatted())
                ModelDataRow(title: Text("Over-the-air fix"), value: exposure.overTheAirCount.formatted())
                if exposure.count == 0 {
                    Text("No recall campaigns on file for this model year.")
                        .font(.dyslexic(.body))
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(exposure.campaigns.enumerated()), id: \.offset) { _, recall in
                    RecallCampaignRow(recall: recall)
                }
            }
        } header: {
            Text("Recall campaigns")
        }
    }

    private func assemblySection(_ vehicle: VehicleSpec) -> some View {
        Section {
            TextField("17-character VIN", text: $vinText)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.system(.body, design: .monospaced))
                .onChange(of: vinText) { _, _ in
                    // A plant shown for an earlier VIN would be wrong for the one now typed.
                    assembly = .idle
                }
            if let message = vinMessage {
                Text(message)
                    .font(.dyslexic(.footnote))
                    .foregroundStyle(.secondary)
            }
            Button("Find assembly plant") {
                Task { await lookUpAssembly() }
            }
            .disabled(!VINChecker.check(vinText).allowsDecode || isLookingUpAssembly)
            assemblyResult(for: vehicle)
        } header: {
            Text("Assembly plant")
        }
    }

    private func methodSection(_ vehicle: VehicleSpec) -> some View {
        Section {
            methodNote("Complaints and recalls are NHTSA records for this make, model and model year.")
            methodNote("Severity weights are FilterFit's own, not NHTSA's: death 5, injury 3, crash or fire 2, other 1. Each complaint counts once, under its highest tier.")
            methodNote("Evidence level counts complaints: under 25 is limited, 25 to 99 is moderate, 100 or more is broad.")
            methodNote("Assembly plant comes from NHTSA's VIN decoder for the VIN you enter.")
            methodNote("Not included yet: a per-vehicle reliability score (it needs production counts), EPA fuel data, curated failure modes, deal valuation and a 5-year cost model.")
            Link(
                "NHTSA complaint records (JSON)",
                destination: ExternalLinks.nhtsaComplaints(make: vehicle.make, model: vehicle.model, year: vehicle.year)
            )
            Link(
                "NHTSA recall records (JSON)",
                destination: ExternalLinks.nhtsaRecalls(make: vehicle.make, model: vehicle.model, year: vehicle.year)
            )
        } header: {
            Text("Method and sources")
        }
    }

    private var emptySection: some View {
        Section {
            VStack(spacing: 12) {
                Image(systemName: "chart.bar.doc.horizontal")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("Choose a vehicle in Lookup, or add one in Garage, to see its model-year records.")
                    .font(.dyslexic(.body))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        }
    }

    // MARK: Pieces

    private func systemRow(_ tally: SystemTally) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(tally.displayName)
                    .font(.dyslexic(.body))
                Spacer(minLength: 12)
                Text(tally.count.formatted())
                    .font(.dyslexic(.body).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            if tally.injuryOrDeathCount > 0 {
                Text("Injury or death: \(tally.injuryOrDeathCount)")
                    .font(.dyslexic(.footnote))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func methodNote(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.dyslexic(.footnote))
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var statusView: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch loadState {
            case .idle, .loaded:
                EmptyView()
            case .loading:
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Loading NHTSA records")
                        .font(.dyslexic(.body))
                        .foregroundStyle(.secondary)
                }
            case .offline:
                Text("You appear to be offline. Model data needs a connection.")
                    .font(.dyslexic(.body))
                    .foregroundStyle(.secondary)
                retryButton
            case .failed:
                Text("Records could not be loaded. Check your connection and try again.")
                    .font(.dyslexic(.body))
                    .foregroundStyle(.secondary)
                retryButton
            }
        }
    }

    private var retryButton: some View {
        Button("Try again") {
            reloadCount += 1
        }
    }

    @ViewBuilder
    private func assemblyResult(for vehicle: VehicleSpec) -> some View {
        switch assembly {
        case .idle:
            EmptyView()
        case .loading:
            ProgressView()
        case .failed:
            Text("Could not look up this VIN. Check your connection and try again.")
                .font(.dyslexic(.body))
                .foregroundStyle(.secondary)
        case .loaded(let record):
            if record.hasPlant {
                if !record.country.isEmpty {
                    ModelDataRow(title: Text("Country"), value: record.country)
                }
                if !record.state.isEmpty {
                    ModelDataRow(title: Text("State"), value: record.state)
                }
                if !record.city.isEmpty {
                    ModelDataRow(title: Text("City"), value: record.city)
                }
                if !record.plant.isEmpty {
                    ModelDataRow(title: Text("Plant"), value: record.plant)
                }
            } else {
                Text("No assembly plant is on file for this VIN.")
                    .font(.dyslexic(.body))
                    .foregroundStyle(.secondary)
            }
            if !record.decodedSummary.isEmpty {
                ModelDataRow(title: Text("Decoded as"), value: record.decodedSummary)
            }
            if record.differs(fromModelYear: vehicle.year) {
                Text("The VIN decodes to a different model year than this vehicle.")
                    .font(.dyslexic(.footnote))
                    .foregroundStyle(.red)
            }
            Link("Source: NHTSA VIN decode (JSON)", destination: ExternalLinks.nhtsaVINPlant(vin: vinText))
        }
    }

    /// What the VIN check has to say about the text typed so far, or nil when it says nothing.
    private var vinMessage: String? {
        switch VINChecker.check(vinText) {
        case .empty, .checkDigitMatches:
            return nil
        case .invalidCharacters(let letters):
            return String(
                format: String.localized("modelData.vin.invalidCharacters", defaultValue: "VINs use only letters and digits, never I, O or Q. Found: %@"),
                letters
            )
        case .tooShort(let count), .tooLong(let count):
            return String(
                format: String.localized("modelData.vin.length", defaultValue: "A VIN has 17 characters. This one has %lld."),
                count
            )
        case .shortOfFull:
            return String.localized("modelData.vin.short", defaultValue: "VINs this short can still decode, but some details may be missing.")
        case .checkDigitMismatch:
            return String.localized("modelData.vin.checkDigit", defaultValue: "The check digit doesn't match, so the VIN may contain a typo.")
        }
    }

    // MARK: Loading

    private func loadRecords() async {
        guard let vehicle else {
            loadState = .idle
            return
        }
        loadState = .loading
        let service = ModelDataService()
        do {
            async let complaints = service.complaints(make: vehicle.make, model: vehicle.model, year: vehicle.year)
            async let recalls = service.recalls(make: vehicle.make, model: vehicle.model, year: vehicle.year)
            let data = ModelDataRecords(complaints: try await complaints, recalls: try await recalls)
            loadState = .loaded(data)
        } catch {
            // A cancelled load belongs to a vehicle or retry that has already been replaced.
            guard !Task.isCancelled else { return }
            if let urlError = error as? URLError, ModelDataLoadState.offlineCodes.contains(urlError.code) {
                loadState = .offline
            } else {
                loadState = .failed
            }
        }
    }

    private func lookUpAssembly() async {
        guard VINChecker.check(vinText).allowsDecode else { return }
        let vin = VINInput.normalize(vinText)
        assembly = .loading
        let outcome: AssemblyState
        do {
            outcome = .loaded(try await ModelDataService().assembly(vin: vin))
        } catch {
            outcome = .failed
        }
        // The VIN may have been edited while the lookup ran. An answer for an earlier VIN is dropped.
        guard VINInput.normalize(vinText) == vin else { return }
        assembly = outcome
    }
}

// MARK: - Supporting types

/// Where the NHTSA records stand for the current vehicle.
private enum ModelDataLoadState: Equatable {
    case idle
    case loading
    case loaded(ModelDataRecords)
    case offline
    case failed

    static var offlineCodes: [URLError.Code] {
        [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed]
    }
}

private struct ModelDataRecords: Equatable {
    let complaints: [NHTSAComplaint]
    let recalls: [NHTSARecall]
}

private enum AssemblyState: Equatable {
    case idle
    case loading
    case loaded(AssemblyRecord)
    case failed
}

private extension EvidenceLevel {
    var title: String {
        switch self {
        case .noComplaints: return String.localized("modelData.evidence.noComplaints", defaultValue: "None")
        case .limited: return String.localized("modelData.evidence.limited", defaultValue: "Limited")
        case .moderate: return String.localized("modelData.evidence.moderate", defaultValue: "Moderate")
        case .broad: return String.localized("modelData.evidence.broad", defaultValue: "Broad")
        }
    }
}

/// A label on the left and a value on the right. VoiceOver reads the pair as one item.
private struct ModelDataRow: View {
    let title: Text
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            title
                .font(.dyslexic(.body))
            Spacer(minLength: 12)
            Text(value)
                .font(.dyslexic(.body).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One recall campaign: the number is the heading, and the detail opens beneath it.
private struct RecallCampaignRow: View {
    let recall: NHTSARecall

    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 10) {
                Text(recall.component)
                    .font(.dyslexic(.subheadline).weight(.semibold))
                if let date = NHTSADate.parse(recall.reportDate) {
                    Text("Reported \(date.formatted(date: .abbreviated, time: .omitted))")
                        .font(.dyslexic(.footnote))
                        .foregroundStyle(.secondary)
                }
                flags
                detail("Summary", recall.summary)
                detail("Consequence", recall.consequence)
                detail("Remedy", recall.remedy)
            }
            .padding(.vertical, 4)
        } label: {
            Text(recall.campaignNumber)
                .font(.dyslexic(.headline))
        }
    }

    @ViewBuilder
    private var flags: some View {
        if recall.doNotDrive {
            Label("Do not drive", systemImage: "exclamationmark.octagon.fill")
                .font(.dyslexic(.footnote).weight(.semibold))
                .foregroundStyle(.red)
        }
        if recall.parkOutside {
            Label("Park outside", systemImage: "car.fill")
                .font(.dyslexic(.footnote).weight(.semibold))
                .foregroundStyle(.orange)
        }
        if recall.overTheAirUpdate {
            Label("Over-the-air fix", systemImage: "antenna.radiowaves.left.and.right")
                .font(.dyslexic(.footnote).weight(.semibold))
                .foregroundStyle(AppColors.mainBlue)
        }
    }

    @ViewBuilder
    private func detail(_ title: LocalizedStringKey, _ text: String) -> some View {
        if !text.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.dyslexic(.caption).weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(text)
                    .font(.dyslexic(.footnote))
            }
        }
    }
}
