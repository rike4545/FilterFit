//
//  ChevroletTraxTests.swift
//  FilterFitTests
//
//  The 1.4L turbo Trax used to be matched to the GM Ecotec turbo group and
//  shown an ACDelco PF64 spin-on. It takes a cartridge, and which cartridge
//  depends on its oil filter housing (GM bulletin 17-NA-184). These tests pin
//  the Trax lookups through the picker and through a VIN decode.
//

import Foundation
import Testing
@testable import FilterFit

@MainActor
struct ChevroletTraxTests {

    private func makeModel(_ suite: String, session: URLSession = .shared) throws -> AppModel {
        let name = "ChevroletTraxTests.\(suite)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return AppModel(defaults: defaults, session: session)
    }

    private func trax(_ year: Int, engine: String) -> VehicleSpec {
        VehicleSpec(
            id: "\(year)|Chevrolet|Trax|LT|\(engine)",
            year: year, make: "Chevrolet", model: "Trax", trim: "LT", engine: engine
        )
    }

    // MARK: Picker

    @Test func pickerOffersTheTraxLineupForEachGeneration() throws {
        let model = try makeModel("picker")

        let first = model.trimOptions(year: 2017, make: "Chevrolet", model: "Trax")
        #expect(first.contains("LS"))
        #expect(first.contains("Premier"))
        #expect(model.engineOptions(year: 2017, make: "Chevrolet", model: "Trax").contains("1.4L Turbo I4"))

        let second = model.trimOptions(year: 2025, make: "Chevrolet", model: "Trax")
        #expect(second.contains("2RS"))
        #expect(model.engineOptions(year: 2025, make: "Chevrolet", model: "Trax").contains("1.2L Turbo I3"))
    }

    @Test func traxTrimsFollowTheUSLineupForEachModelYear() throws {
        let model = try makeModel("picker-years")
        func trims(_ year: Int) -> [String] {
            model.trimOptions(year: year, make: "Chevrolet", model: "Trax")
        }

        // First generation: LTZ through 2016, Premier from 2017 to 2020, and only
        // LS and LT in 2021 and 2022.
        #expect(trims(2015).contains("LTZ"))
        #expect(!trims(2015).contains("Premier"))
        #expect(trims(2019).contains("Premier"))
        #expect(trims(2021) == ["LS", "LT"])

        // The US Trax began with the 2015 model year, and no 2023 model year was sold.
        #expect(trims(2012).isEmpty)
        #expect(trims(2023).isEmpty)
    }

    // MARK: Oil filter

    @Test func firstGenerationTraxAsksAboutTheHousingCapInsteadOfGuessing() throws {
        let model = try makeModel("oil-14t")
        let results = model.filterRecommendations(for: trax(2017, engine: "1.4L Turbo I4"), category: .oilFilter)

        let advisory = try #require(results.first)
        #expect(advisory.isAdvisory)
        #expect(advisory.note.contains("PF2257G"))
        #expect(advisory.note.contains("PF2263G"))
        #expect(advisory.note.contains("CH10246"))
        #expect(advisory.note.contains("CH12246"))

        // No card may assert one cartridge, and none may offer the PF64 spin-on.
        #expect(results.allSatisfy { $0.filterModel == nil })
        #expect(!results.contains { $0.note.contains("PF64") })

        let fram = try #require(results.first { $0.brand == "FRAM" })
        #expect(fram.note.contains("CH10246"))
        #expect(fram.note.contains("CH12246"))
    }

    @Test func anUnspecifiedEngineStillGetsTheHousingQuestion() throws {
        // The 2015–2022 Trax was only sold with the 1.4L turbo.
        let model = try makeModel("oil-unspecified")
        let results = model.filterRecommendations(for: trax(2019, engine: "Unspecified"), category: .oilFilter)
        #expect(results.first?.isAdvisory == true)
        #expect(results.first?.note.contains("PF2257G") == true)
    }

    @Test func theEcotecSpinOnGroupNoLongerClaimsTheFirstGeneration14T() throws {
        #expect(CrossReferenceCatalog.oilFitment(make: "Chevrolet", model: "Trax", engine: "1.4L Turbo I4", year: 2017) == nil)
        #expect(CrossReferenceCatalog.oilFitment(make: "Buick", model: "Encore", engine: "1.4L Turbo I4", year: 2016) == nil)
        #expect(CrossReferenceCatalog.oilFitment(make: "Chevrolet", model: "Sonic", engine: "1.4L Turbo I4", year: 2015) == nil)

        // Engines that really take the PF64 keep it.
        let equinox = try #require(CrossReferenceCatalog.oilFitment(
            make: "Chevrolet", model: "Equinox", engine: "1.5L Turbo I4", year: 2019
        ))
        #expect(CrossReferenceCatalog.part(in: equinox, brand: "OEM") == "PF64")
    }

    @Test func housingRuleStaysWithinItsModelsAndYears() {
        // A Sonic could have the 1.8L, so an unknown engine is not assumed.
        #expect(!GMTurboOilHousing.applies(
            make: "Chevrolet", model: "Sonic", engine: "Unspecified", year: 2016,
            offeredEngines: ["1.8L I4", "1.4L Turbo I4", "Unspecified"]
        ))
        #expect(!GMTurboOilHousing.applies(make: "Buick", model: "Encore GX", engine: "1.3L Turbo I3", year: 2021))
        #expect(!GMTurboOilHousing.applies(make: "Chevrolet", model: "Trax", engine: "1.2L Turbo I3", year: 2025))
        #expect(!GMTurboOilHousing.applies(make: "Chevrolet", model: "Cruze", engine: "1.4L Turbo I4", year: 2018))
        #expect(GMTurboOilHousing.applies(make: "Chevrolet", model: "Cruze", engine: "1.4L Turbo I4", year: 2014))
    }

    @Test func secondGenerationTraxIsNotGivenFirstGenerationParts() throws {
        let model = try makeModel("oil-12t")
        let results = model.filterRecommendations(for: trax(2025, engine: "1.2L Turbo I3"), category: .oilFilter)
        #expect(!results.contains { $0.isAdvisory && $0.note.contains("PF2257G") })
        #expect(!results.contains { ["PF64", "PF2257G", "PF2263G", "CH10246", "CH12246"].contains($0.filterModel ?? "") })
    }

    @Test func bothCartridgesAreFoundByPartNumber() {
        #expect(CrossReferenceCatalog.lookup("CH10246").contains { $0.parts.contains { $0.partNumber == "PF2257G" } })
        #expect(CrossReferenceCatalog.lookup("PF2263G").contains { $0.parts.contains { $0.partNumber == "CH12246" } })
        // WIX's own alert: 57674 is for the black (Hengst) cap only.
        #expect(!GMTurboOilHousing.ufi.parts.contains { $0.partNumber == "57674" })
    }

    // MARK: Engine air

    @Test func firstGenerationTraxGetsThePublishedEngineAirFilter() throws {
        let model = try makeModel("air-14t")
        let results = model.filterRecommendations(for: trax(2018, engine: "1.4L Turbo I4"), category: .engineAirFilter)

        #expect(results.first { $0.brand == "FRAM" }?.filterModel == "CA11501")
        #expect(results.first { $0.brand == "WIX" }?.filterModel == "WA10255")
        #expect(results.first { $0.brand == "OEM" }?.filterModel == "95021102")

        let purolator = results.filter { $0.brand.lowercased().contains("purolator") }
        #expect(purolator.count == 1)
        #expect(purolator.first?.filterModel == "A26319")
    }

    @Test func secondGenerationTraxIsNotGivenTheOldEngineAirFilter() throws {
        let model = try makeModel("air-12t")
        let results = model.filterRecommendations(for: trax(2025, engine: "1.2L Turbo I3"), category: .engineAirFilter)
        #expect(!results.contains { ["CA11501", "WA10255", "A26319", "95021102"].contains($0.filterModel ?? "") })
    }

    // MARK: VIN decode

    @Test func aDecodedTraxVINReachesTheSameOilAnswer() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [TraxVINStubURLProtocol.self]
        let model = try makeModel("vin", session: URLSession(configuration: configuration))

        let vehicle = try #require(await model.decodeVIN("3GNCJLSB5HL100000"))
        #expect(vehicle.make == "Chevrolet")
        #expect(vehicle.model == "Trax")
        #expect(vehicle.year == 2017)
        #expect(vehicle.engine.contains("1.4L Turbo"))

        let results = model.filterRecommendations(for: vehicle, category: .oilFilter)
        #expect(results.first?.isAdvisory == true)
        #expect(results.first?.note.contains("PF2263G") == true)
    }
}

/// Answers NHTSA's VIN decode with the fields a 2017 Trax returns, and fails
/// everything else (the data-dictionary call), which the app tolerates.
private final class TraxVINStubURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, url.path.contains("DecodeVinExtended") else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        let rows: [(String, Int, String)] = [
            ("Make", 26, "CHEVROLET"),
            ("Model", 28, "Trax"),
            ("Model Year", 29, "2017"),
            ("Trim", 38, "LT"),
            ("Displacement (L)", 13, "1.4"),
            ("Engine Number of Cylinders", 9, "4"),
            ("Engine Configuration", 64, "In-Line"),
            ("Engine Model", 18, "LUV"),
            ("Turbo", 135, "Yes")
        ]
        let results = rows.map { ["Variable": $0.0, "VariableId": $0.1, "Value": $0.2] as [String: Any] }
        let data = (try? JSONSerialization.data(withJSONObject: ["Results": results])) ?? Data()
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
