//
//  FilterFitIntentTests.swift
//  FilterFitTests
//
//  Covers the App Intents entity layer and the scanner's trust gate. Neither
//  Siri nor the on-device model can be driven from a unit test, so these
//  exercise the parts that decide what those surfaces are allowed to say.
//

import Foundation
import Testing
@testable import FilterFit

struct FilterFitIntentTests {

    private func camry(engine: String = "2.5L I4") -> VehicleSpec {
        VehicleSpec.make(year: 2017, make: "Toyota", model: "Camry", trim: "LE", engine: engine)
    }

    // MARK: Entities

    @Test func vehicleEntityRoundTripsItsSpec() async throws {
        let spec = camry()
        let entity = VehicleEntity(spec)

        #expect(entity.id == spec.id)
        #expect(entity.spec == spec)
    }

    @Test func filterCategoryEnumCoversEveryAppCategory() async throws {
        // A category the enum cannot represent would silently become an oil
        // filter in Siri, so every case must map both ways.
        for category in FilterCategory.allCases {
            #expect(FilterCategoryAppEnum(category).category == category)
        }
        #expect(FilterCategoryAppEnum.allCases.count == FilterCategory.allCases.count)
    }

    @Test func spokenSummaryDeclinesRatherThanApproximateAnUnknownPart() async throws {
        let unknown = FilterRecommendation(
            id: "x", brand: "STP", filterModel: nil, oemReference: "90915-YZZF2",
            confidence: .verify, note: "", merchants: []
        )
        let known = FilterRecommendation(
            id: "y", brand: "WIX", filterModel: "51394", oemReference: "90915-YZZF2",
            confidence: .likely, note: "", merchants: []
        )

        let unknownSummary = FilterRecommendationEntity(unknown).spokenSummary
        #expect(unknownSummary.contains("doesn't have a confirmed part number"))
        // Siri must not read out a number the app did not resolve.
        #expect(!unknownSummary.contains("STP S"))

        #expect(FilterRecommendationEntity(known).spokenSummary.contains("51394"))
    }

    @Test func recommendationEntityCarriesCrossReferencesThrough() async throws {
        let recommendation = FilterRecommendation(
            id: "z", brand: "WIX", filterModel: "51394", oemReference: "90915-YZZF2",
            confidence: .likely, note: "", merchants: [],
            crossReferences: ["OEM 90915-YZZF2", "FRAM PH4967"]
        )

        #expect(FilterRecommendationEntity(recommendation).crossReferences.contains("FRAM PH4967"))
    }

    // MARK: Scanner trust gate

    @Test func scannerMarksCataloguedNumbersAsRecognized() async throws {
        let known = PartScanIntelligence.finalize(
            partNumber: "51394", brand: "WIX", source: .barcode
        )
        #expect(known.isRecognized)
        #expect(known.confidenceNote.contains("matched in the cross-reference catalog"))
    }

    @Test func scannerFlagsNumbersTheCatalogDoesNotKnow() async throws {
        // Reading a number off a box is not the same as the app vouching for
        // it — an unrecognised reading has to say so.
        let unknown = PartScanIntelligence.finalize(
            partNumber: "ZZ99999", brand: nil, source: .modelReading
        )
        #expect(!unknown.isRecognized)
        #expect(unknown.confidenceNote.contains("verify"))
    }

    @Test func scannerNormalisesCaseAndWhitespace() async throws {
        let result = PartScanIntelligence.finalize(
            partNumber: "  ph4967 ", brand: "FRAM", source: .textHeuristic
        )
        #expect(result.partNumber == "PH4967")
        #expect(result.isRecognized)
    }

    @Test @MainActor func scannerAlwaysHasAWorkingPathAndDescribesIt() async throws {
        // The app deploys to iOS 26, so the Vision floor must always be present
        // and whichever path is live must be able to describe itself. This
        // passes on both OS versions by design — it is asserting that the
        // enhanced path is optional, not that it is absent.
        let capability = PartScanIntelligence.capability
        #expect(!capability.explanation.isEmpty)
        #expect(
            capability == .textRecognition || capability == .modelReading,
            "every device must resolve to one of the two supported paths"
        )
    }

    @Test func barcodeReadingsAreDistinguishedFromTextReadings() async throws {
        let barcode = PartScanIntelligence.finalize(partNumber: "51394", brand: nil, source: .barcode)
        let text = PartScanIntelligence.finalize(partNumber: "51394", brand: nil, source: .textHeuristic)

        // A decoded barcode is an exact identifier; OCR is a reading. The UI
        // leans on this distinction, so it must not collapse.
        #expect(barcode.confidenceNote != text.confidenceNote)
        #expect(barcode.confidenceNote.contains("barcode"))
    }
}
