import Testing
@testable import FilterFit

struct OilSpecCatalogTests {

    @Test func aFiveSevenHemiTakesFiveTwentyAndSevenQuarts() async throws {
        let spec = OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2016, engine: "5.7L V8 HEMI")
        #expect(spec?.viscosity == "5W-20")
        #expect(spec?.quarts == 7)
        #expect(spec?.liters == 6.6)
    }

    @Test func aPentastarMatchesBothEngineNameFormats() async throws {
        // The picker says "3.6L V6 (Pentastar)"; the VIN decoder says "3.6L V6".
        let picker = OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2016, engine: "3.6L V6 (Pentastar)")
        let decoded = OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2016, engine: "3.6L V6")
        #expect(picker?.quarts == 6)
        #expect(picker == decoded)
    }

    @Test func theTwentyElevenRam1500FiguresComeFromItsManual() async throws {
        let threeSeven = OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2011, engine: "3.7L V6")
        #expect(threeSeven?.viscosity == "5W-20")
        #expect(threeSeven?.quarts == 5)

        let fourSeven = OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2011, engine: "4.7L V8")
        #expect(fourSeven?.quarts == 6)

        let fiveSeven = OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2011, engine: "5.7L V8 HEMI")
        #expect(fiveSeven?.quarts == 7)
    }

    @Test func noFigureIsGuessedOutsideTheSourcedYearsAndEngines() async throws {
        #expect(OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2010, engine: "5.7L V8 HEMI") == nil)
        #expect(OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2016, engine: "3.0L EcoDiesel V6") == nil)
        #expect(OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2019, engine: "5.7L V8 HEMI") == nil)
        #expect(OilSpecCatalog.spec(make: "Ram", model: "1500", year: 2016, engine: "Unspecified") == nil)
    }

    @Test func displacementComesFromTheFrontOfTheEngineName() async throws {
        #expect(OilSpecCatalog.displacementKey("5.7L V8 HEMI") == "5.7")
        #expect(OilSpecCatalog.displacementKey("2.0T") == "2.0")
        #expect(OilSpecCatalog.displacementKey("Unspecified") == nil)
    }
}

struct RamSubmodelTests {

    @Test func aTwentyFourteenRam1500OffersItsOwnTrimsAndEngines() async throws {
        let trims = TrimCatalog.trims(make: "Ram", model: "1500", year: 2014) ?? []
        #expect(trims.contains("Tradesman"))
        #expect(!trims.contains("TRX"))

        let engines = EngineCatalog.engines(make: "Ram", model: "1500", year: 2014) ?? []
        #expect(engines.contains("3.0L EcoDiesel V6"))
        #expect(!engines.contains("6.2L Supercharged V8 (TRX)"))
    }

    @Test func aTwentyThirteenRam1500HasNoEcoDiesel() async throws {
        let engines = EngineCatalog.engines(make: "Ram", model: "1500", year: 2013) ?? []
        #expect(!engines.contains("3.0L EcoDiesel V6"))
        #expect(engines.contains("3.6L V6 (Pentastar)"))
    }

    @Test func newerRam1500sStillUseTheTRXLists() async throws {
        let trims = TrimCatalog.trims(make: "Ram", model: "1500", year: 2021) ?? []
        #expect(trims.contains("TRX"))

        let engines = EngineCatalog.engines(make: "Ram", model: "1500", year: 2021) ?? []
        #expect(engines.contains("6.2L Supercharged V8 (TRX)"))
    }
}
