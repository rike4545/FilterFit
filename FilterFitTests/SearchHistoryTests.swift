import Foundation
import Testing
@testable import FilterFit

struct SearchHistoryTests {

    private func vehicle(_ trim: String = "LT") -> VehicleSpec {
        VehicleSpec(
            id: "2020|Chevrolet|Trax|\(trim)|1.4",
            year: 2020, make: "Chevrolet", model: "Trax", trim: trim, engine: "1.4"
        )
    }

    private func record(
        _ vehicle: VehicleSpec,
        _ category: FilterCategory = .oilFilter,
        pinned: Bool = false,
        label: SearchLabel? = nil,
        at seconds: TimeInterval = 0
    ) -> LookupRecord {
        LookupRecord(
            id: UUID(),
            timestamp: Date(timeIntervalSince1970: seconds),
            vehicle: vehicle,
            category: category,
            resultCount: 3,
            isPinned: pinned,
            label: label
        )
    }

    @Test func rerunningASearchMovesItToTheTopAndKeepsItSavedWithItsLabel() {
        let trax = vehicle()
        let older = record(trax, pinned: true, label: .work, at: 1)
        let other = record(vehicle("LS"), at: 2)
        let rerun = record(trax, at: 3)

        let result = SearchHistory.recording(rerun, in: [other, older])

        #expect(result.count == 2)
        #expect(result.first?.timestamp == rerun.timestamp)
        #expect(result.first?.isPinned == true)
        #expect(result.first?.label == .work)
    }

    @Test func trimmingKeepsEverySavedSearchAndOnlyTheNewestRecentOnes() {
        var records = [record(vehicle("A"), pinned: true, at: 0)]
        for index in 0..<30 {
            records.append(record(vehicle("R\(index)"), at: TimeInterval(100 + index)))
        }

        let trimmed = SearchHistory.trimmed(records)

        #expect(trimmed.filter(\.isPinned).count == 1)
        #expect(trimmed.filter { !$0.isPinned }.count == SearchHistory.recentLimit)
    }

    @Test func filteringByTextCategoryLabelAndSavedState() {
        let trax = vehicle()
        let oil = record(trax, .oilFilter, pinned: true, label: .work, at: 1)
        let air = record(trax, .engineAirFilter, label: .custom("Mom's car"), at: 2)
        let all = [oil, air]

        #expect(SearchHistory.filtered(all, query: "trax", category: nil, label: nil, savedOnly: false).count == 2)
        #expect(SearchHistory.filtered(all, query: "", category: .engineAirFilter, label: nil, savedOnly: false) == [air])
        #expect(SearchHistory.filtered(all, query: "", category: nil, label: .work, savedOnly: false) == [oil])
        #expect(SearchHistory.filtered(all, query: "mom", category: nil, label: nil, savedOnly: false) == [air])
        #expect(SearchHistory.filtered(all, query: "", category: nil, label: nil, savedOnly: true) == [oil])
    }

    @Test func editingIntoAnExistingSearchFoldsTheTwinIntoOneEntry() {
        let trax = vehicle("LT")
        let first = record(trax, pinned: true, at: 1)
        let second = record(vehicle("LS"), at: 2)

        let result = SearchHistory.edited(
            [first, second],
            id: second.id,
            vehicle: trax,
            category: .oilFilter,
            label: .personal,
            at: Date(timeIntervalSince1970: 9)
        )

        #expect(result.count == 1)
        #expect(result.first?.id == second.id)
        #expect(result.first?.isPinned == true)
        #expect(result.first?.label == .personal)
    }

    @Test func typedLabelsAreTrimmedAndCapped() {
        #expect(SearchLabel.fromTyped("   ") == nil)
        #expect(SearchLabel.fromTyped("  Garage  ") == .custom("Garage"))
        #expect(SearchLabel.fromTyped(String(repeating: "x", count: 40))?.customName?.count == 24)
    }

    @Test func savedSearchesRoundTripThroughStorage() throws {
        let name = "searchHistory.test.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let saved = [record(vehicle(), pinned: true, label: .custom("Trip"), at: 5)]

        SearchHistory.save(saved, to: defaults)

        #expect(SearchHistory.load(from: defaults) == saved)
    }

    @Test func resultsScreenFindsTheSearchItWasOpenedFrom() {
        let trax = vehicle()
        let saved = record(trax, .oilFilter, pinned: true, label: .project, at: 1)
        let other = record(trax, .engineAirFilter, label: .work, at: 2)

        #expect(SearchHistory.search(for: trax, category: .oilFilter, in: [saved, other])?.id == saved.id)
        #expect(SearchHistory.search(for: vehicle("LS"), category: .oilFilter, in: [saved, other]) == nil)
    }

    @Test func labellingASearchSavesItSoTrimmingKeepsIt() {
        let first = record(vehicle("A"), at: 0)
        var records = SearchHistory.labeled([first], id: first.id, label: .project)
        for index in 0..<30 {
            records.append(record(vehicle("R\(index)"), at: TimeInterval(100 + index)))
        }

        let trimmed = SearchHistory.trimmed(records)
        let kept = trimmed.first(where: { $0.id == first.id })

        #expect(kept?.label == .project)
        #expect(kept?.isPinned == true)
    }

    @Test func removingALabelKeepsTheSearch() {
        let first = record(vehicle(), at: 0)
        let labelled = SearchHistory.labeled([first], id: first.id, label: .work)
        let cleared = SearchHistory.labeled(labelled, id: first.id, label: nil)

        #expect(cleared.count == 1)
        #expect(cleared.first?.label == nil)
    }
}
