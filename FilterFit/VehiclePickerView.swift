import SwiftUI

struct VehiclePickerView: View {
    @Environment(AppModel.self) private var model

    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var selectedMake: String = ""
    @State private var selectedModel: String = ""       // base model, e.g. "Civic"
    @State private var selectedSubmodel: String = ""    // variant, e.g. "Civic Si"
    @State private var selectedTrim: String = ""
    @State private var selectedEngine: String = "Unspecified"
    @State private var isOver75kMiles = false
    @State private var destinationVehicle: VehicleSpec?

    /// Generic trims offered when the catalog has no specific trims for a
    /// live-sourced vehicle, so the field is always usable.
    private static let fallbackTrims = ["Base", "Standard", "Sport", "Premium", "Limited"]

    var body: some View {
        Form {
            Section("Vehicle Selectors") {
                Picker("Year", selection: $selectedYear) {
                    ForEach(years, id: \.self) { year in
                        Text(String(year)).tag(year)
                    }
                }
                .onChange(of: selectedYear) { _, _ in
                    resetMakeAndBelow()
                    model.liveModelsForSelection = []
                    Task { await model.loadLiveMakesIfNeeded() }
                }

                Picker("Make", selection: $selectedMake) {
                    Text("Select").tag("")
                    ForEach(makes, id: \.self) { make in
                        Text(make).tag(make)
                    }
                }
                .disabled(makes.isEmpty)
                .onChange(of: selectedMake) { _, _ in
                    resetModelAndBelow()
                    Task {
                        await model.loadLiveModels(year: selectedYear, make: selectedMake)
                    }
                }

                Picker("Model", selection: $selectedModel) {
                    Text("Select").tag("")
                    ForEach(baseModels, id: \.self) { modelName in
                        Text(modelName).tag(modelName)
                    }
                }
                .disabled(selectedMake.isEmpty)
                .onChange(of: selectedModel) { _, _ in
                    selectedSubmodel = selectedModel
                    refreshTrimAndEngine()
                }

                // Only shown when the base model actually has variants.
                if submodels.count > 1 {
                    Picker("Submodel", selection: $selectedSubmodel) {
                        ForEach(submodels, id: \.self) { submodel in
                            Text(submodelLabel(submodel)).tag(submodel)
                        }
                    }
                    .onChange(of: selectedSubmodel) { _, _ in
                        refreshTrimAndEngine()
                    }
                }

                Picker("Trim", selection: $selectedTrim) {
                    ForEach(trims, id: \.self) { trim in
                        Text(trim).tag(trim)
                    }
                }
                .disabled(selectedModel.isEmpty)
                .onChange(of: selectedTrim) { _, _ in
                    selectedEngine = engineOptions.first ?? "Unspecified"
                }

                Picker("Engine", selection: $selectedEngine) {
                    ForEach(engineOptions, id: \.self) { engine in
                        Text(engine).tag(engine)
                    }
                }
                .disabled(selectedModel.isEmpty)

                Toggle("Over 75,000 miles?", isOn: $isOver75kMiles)

                if model.isLoadingLiveMakes || model.isLoadingLiveModels {
                    ProgressView("Loading selector data...")
                }

                if let error = model.liveMakeModelError, !error.isEmpty {
                    Text(error)
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }
            }

            if let selectedVehicle {
                Section("Selected Vehicle") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selectedVehicle.displayName)
                            .font(.dyslexic(.headline))
                        Text(selectedVehicle.detailLine)
                            .font(.dyslexic(.subheadline))
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button("Use This Vehicle") {
                        model.selectedVehicle = selectedVehicle
                        model.applyMileagePreference(over75k: isOver75kMiles, for: selectedVehicle)
                        destinationVehicle = selectedVehicle
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationTitle("Select Vehicle")
        .safeAreaInset(edge: .bottom, spacing: 0) {
            AdBannerView(adUnitID: AdsManager.AdUnit.banner)
        }
        .navigationDestination(item: $destinationVehicle) { vehicle in
            CategoryPickerView(vehicle: vehicle)
        }
        .onAppear {
            Task {
                await model.loadLiveMakesIfNeeded()
            }
        }
    }

    // MARK: Selection resets

    private func resetMakeAndBelow() {
        selectedMake = ""
        resetModelAndBelow()
    }

    private func resetModelAndBelow() {
        selectedModel = ""
        selectedSubmodel = ""
        selectedTrim = ""
        selectedEngine = "Unspecified"
    }

    private func refreshTrimAndEngine() {
        selectedTrim = trims.first ?? "Base"
        selectedEngine = engineOptions.first ?? "Unspecified"
    }

    // MARK: Option sources

    private var years: [Int] {
        let current = Calendar.current.component(.year, from: Date())
        return Array((1981...current).reversed())
    }

    private var makes: [String] {
        model.liveMakes
    }

    private var groupedModels: [(base: String, submodels: [String])] {
        guard !selectedMake.isEmpty else { return [] }
        return model.groupedModels(model.liveModelsForSelection)
    }

    private var baseModels: [String] {
        groupedModels.map(\.base)
    }

    private var submodels: [String] {
        guard !selectedModel.isEmpty else { return [] }
        return groupedModels.first(where: { $0.base == selectedModel })?.submodels ?? [selectedModel]
    }

    /// The model name actually used for lookups — the chosen submodel if any.
    private var effectiveModel: String {
        selectedSubmodel.isEmpty ? selectedModel : selectedSubmodel
    }

    /// Shows the base option as "<Model> (Base)" and variants by their full name.
    private func submodelLabel(_ submodel: String) -> String {
        submodel == selectedModel ? "\(submodel) (Base)" : submodel
    }

    private var trims: [String] {
        guard !selectedMake.isEmpty, !effectiveModel.isEmpty else { return [] }
        let curated = model.trimOptions(year: selectedYear, make: selectedMake, model: effectiveModel)
        return curated.isEmpty ? Self.fallbackTrims : curated
    }

    private var engineOptions: [String] {
        guard !selectedMake.isEmpty, !effectiveModel.isEmpty else { return ["Unspecified"] }

        // Prefer engines specific to the chosen trim when the catalog has them.
        if !selectedTrim.isEmpty {
            let trimEngines = model.availableEngines(
                year: selectedYear, make: selectedMake, model: effectiveModel, trim: selectedTrim
            )
            if !trimEngines.isEmpty { return trimEngines }
        }

        return model.engineOptions(year: selectedYear, make: selectedMake, model: effectiveModel)
    }

    private var selectedVehicle: VehicleSpec? {
        guard !selectedMake.isEmpty, !effectiveModel.isEmpty else { return nil }
        return VehicleSpec.make(
            year: selectedYear,
            make: selectedMake,
            model: effectiveModel,
            trim: selectedTrim,
            engine: selectedEngine
        )
    }
}
