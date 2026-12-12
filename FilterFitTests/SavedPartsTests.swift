//
//  SavedPartsTests.swift
//  FilterFitTests
//
//  The Saved Parts Shelf: a double-tapped Results card is saved once, with its
//  affiliate link, and the shelf is still there after the app restarts.
//

import Foundation
import Testing
@testable import FilterFit

@MainActor
struct SavedPartsTests {

    private let vehicle = VehicleSpec(
        id: "2011|Mazda|CX-7|i Sport|2.3L",
        year: 2011,
        make: "Mazda",
        model: "CX-7",
        trim: "i Sport",
        engine: "2.3L Turbo"
    )

    private let buyURL = URL(string: "https://www.amazon.com/dp/B00TESTPART")!

    private func makeDefaults() -> UserDefaults {
        let suite = "SavedPartsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    private func card(
        partNumber: String? = "PH7317",
        isAdvisory: Bool = false
    ) -> FilterRecommendation {
        FilterRecommendation(
            id: UUID().uuidString,
            brand: "Fram",
            filterModel: partNumber,
            oemReference: nil,
            confidence: .exact,
            note: "Test card",
            merchants: [
                MerchantOffer(
                    id: "amazon-affiliate",
                    merchant: "Amazon",
                    subtitle: "Affiliate link",
                    url: buyURL,
                    isAffiliate: true
                )
            ],
            isAdvisory: isAdvisory
        )
    }

    @Test func savedPartRoundTripsThroughStorage() throws {
        let defaults = makeDefaults()
        let part = SavedPart(
            category: .oilFilter,
            brand: "Fram",
            partNumber: "PH7317",
            vehicle: vehicle,
            buyMerchant: "Amazon",
            buyURL: buyURL
        )

        SavedPartRules.save([part], to: defaults)

        #expect(SavedPartRules.load(from: defaults) == [part])
    }

    @Test func doubleTappingAResultTwiceSavesItOnce() throws {
        let model = AppModel(defaults: makeDefaults())
        let result = card()

        let firstTap = model.saveToShelf(result, category: .oilFilter, vehicle: vehicle)
        let secondTap = model.saveToShelf(result, category: .oilFilter, vehicle: vehicle)

        #expect(firstTap)
        #expect(!secondTap)
        #expect(model.savedParts.count == 1)
        #expect(model.isOnShelf(result, category: .oilFilter, vehicle: vehicle))
    }

    @Test func aSavedPartKeepsItsAffiliateLink() throws {
        let model = AppModel(defaults: makeDefaults())

        model.saveToShelf(card(), category: .oilFilter, vehicle: vehicle)

        #expect(model.savedParts.first?.buyURL == buyURL)
        #expect(model.savedParts.first?.buyMerchant == "Amazon")
    }

    @Test func theShelfSurvivesANewModelLoadingTheSameDefaults() throws {
        let defaults = makeDefaults()
        AppModel(defaults: defaults).saveToShelf(card(), category: .oilFilter, vehicle: vehicle)

        let reloaded = AppModel(defaults: defaults)

        #expect(reloaded.savedParts.count == 1)
        #expect(reloaded.savedParts.first?.partNumber == "PH7317")
    }

    @Test func resultsWithoutAConfirmedNumberOrThatAreGuidanceCannotBeSaved() throws {
        let model = AppModel(defaults: makeDefaults())

        let unnumbered = model.saveToShelf(card(partNumber: nil), category: .oilFilter, vehicle: vehicle)
        let guidance = model.saveToShelf(card(isAdvisory: true), category: .oilFilter, vehicle: vehicle)

        #expect(!unnumbered)
        #expect(!guidance)
        #expect(model.savedParts.isEmpty)
    }

    @Test func removingFromTheShelfIsKeptAfterARestart() throws {
        let defaults = makeDefaults()
        let model = AppModel(defaults: defaults)
        model.saveToShelf(card(), category: .oilFilter, vehicle: vehicle)

        model.removeFromShelf(at: IndexSet(integer: 0))

        #expect(AppModel(defaults: defaults).savedParts.isEmpty)
    }
}
