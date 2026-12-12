//
//  VehiclePickerDataTests.swift
//  FilterFitTests
//
//  The picker used to read trims and engines from a four-vehicle demo catalog
//  before the curated tables, so a 2018 F-150 offered only "XLT" and, under
//  XLT, only "3.5 EcoBoost". These tests pin the picker to the curated data.
//

import Foundation
import Testing
@testable import FilterFit

@MainActor
struct VehiclePickerDataTests {

    private func makeModel(_ suite: String) throws -> AppModel {
        let defaults = try #require(UserDefaults(suiteName: "VehiclePickerDataTests.\(suite)"))
        defaults.removePersistentDomain(forName: "VehiclePickerDataTests.\(suite)")
        return AppModel(defaults: defaults)
    }

    @Test func formerDemoVehiclesOfferTheirFullCuratedTrimLineup() throws {
        let model = try makeModel("trims")

        let f150 = model.trimOptions(year: 2018, make: "Ford", model: "F-150")
        #expect(f150 == TrimCatalog.trims(make: "Ford", model: "F-150", year: 2018))
        #expect(f150.contains("XL"))
        #expect(f150.contains("Lariat"))

        let accord = model.trimOptions(year: 2020, make: "Honda", model: "Accord")
        #expect(accord == TrimCatalog.trims(make: "Honda", model: "Accord", year: 2020))
        #expect(accord.contains("LX"))
        #expect(accord.contains("Touring"))

        let camry = model.trimOptions(year: 2017, make: "Toyota", model: "Camry")
        #expect(camry == TrimCatalog.trims(make: "Toyota", model: "Camry", year: 2017))
        #expect(camry.count > 1)
    }

    @Test func formerDemoVehiclesOfferTheirRealEngines() throws {
        let model = try makeModel("engines")

        let f150 = model.engineOptions(year: 2018, make: "Ford", model: "F-150")
        #expect(f150.contains("2.7L EcoBoost V6"))
        #expect(f150.contains("5.0L V8 (Coyote)"))
        #expect(f150.contains("3.5L EcoBoost V6"))
        #expect(!f150.contains("3.5 EcoBoost"))
        #expect(f150.last == "Unspecified")

        let accord = model.engineOptions(year: 2020, make: "Honda", model: "Accord")
        #expect(accord.count > 2)
        #expect(!accord.contains("1.5T"))
    }

    @Test func uncataloguedModelsFallBackToUnspecifiedOnly() throws {
        let model = try makeModel("unknown")
        #expect(model.trimOptions(year: 2020, make: "Zzyzx Motors", model: "Roadster").isEmpty)
        #expect(model.engineOptions(year: 2020, make: "Zzyzx Motors", model: "Roadster") == ["Unspecified"])
    }

    @Test func mazdaCX7OffersTheTrimsOfItsModelYear() throws {
        let model = try makeModel("cx7")
        #expect(model.trimOptions(year: 2011, make: "Mazda", model: "CX-7") == ["i SV", "i Sport", "i Touring", "s Touring", "s Grand Touring"])
        #expect(model.trimOptions(year: 2008, make: "Mazda", model: "CX-7") == ["Sport", "Touring", "Grand Touring"])
    }

    @Test func olderYearsWithoutACuratedLineupGetNoGuessedTrims() throws {
        let model = try makeModel("older")
        // The luxury make default is a 2015+ lineup, so a 2011 Z4 gets no trims.
        #expect(model.trimOptions(year: 2011, make: "BMW", model: "Z4").isEmpty)
        #expect(model.trimOptions(year: 2024, make: "BMW", model: "Z4") == ["Base", "Premium", "M Sport", "M"])
    }

    @Test func aSavedGenericTrimReadsAsUnspecifiedWhenTheLineupIsKnown() throws {
        // "Premium" came from the old generic list; the 2011 CX-7 has no Premium trim.
        let cx7 = VehicleSpec.make(year: 2011, make: "MAZDA", model: "CX-7", trim: "Premium", engine: "Unspecified")
        #expect(cx7.currentTrim == "Unspecified")
        let touring = VehicleSpec.make(year: 2011, make: "MAZDA", model: "CX-7", trim: "i Touring", engine: "Unspecified")
        #expect(touring.currentTrim == "i Touring")
        // With no curated lineup there is nothing to check against, so the stored name stays.
        let roadster = VehicleSpec.make(year: 2020, make: "Zzyzx Motors", model: "Roadster", trim: "Premium", engine: "Unspecified")
        #expect(roadster.currentTrim == "Premium")
    }

    @Test func searchWordsLeaveOutThePlaceholders() throws {
        #expect(VehicleSpec.searchWords(["2011", "MAZDA", "CX-7", "Unspecified", "Base", "oil filter"]) == "2011 MAZDA CX-7 oil filter")
    }

    @Test func purolatorCardsNeverCarryParenthesisedAlternates() throws {
        let model = try makeModel("purolator")
        let camry = VehicleSpec.make(
            year: 2011, make: "Toyota", model: "Camry", trim: "SE", engine: "3.5L V6 (2GR-FE)"
        )
        let cards = model.filterRecommendations(for: camry, category: .oilFilter)
        let purolator = cards.filter { $0.brand.lowercased().contains("purolator") }
        #expect(!purolator.isEmpty)
        #expect(purolator.allSatisfy { !($0.filterModel ?? "").contains("(alts:") })
    }
}

/// Fails every request as if the device had no connection.
private final class OfflineURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
    }
    override func stopLoading() {}
}

@MainActor
struct VINDecodeOfflineTests {

    private func makeOfflineModel(_ suite: String) throws -> AppModel {
        let defaults = try #require(UserDefaults(suiteName: "VINDecodeOfflineTests.\(suite)"))
        defaults.removePersistentDomain(forName: "VINDecodeOfflineTests.\(suite)")
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [OfflineURLProtocol.self]
        return AppModel(defaults: defaults, session: URLSession(configuration: configuration))
    }

    /// These prefixes used to return a fixed demo vehicle when NHTSA could not
    /// be reached, whatever the VIN's real year and engine were.
    @Test(arguments: ["1FTFW1E50JFA12345", "1HGCM82633A004352", "5YJ3E1EA7KF317000"])
    func offlineDecodeNamesNoVehicle(vin: String) async throws {
        let model = try makeOfflineModel("offline")
        #expect(await model.decodeVINDetailed(vin) == nil)
        #expect(await model.decodeVIN(vin) == nil)
    }
}
