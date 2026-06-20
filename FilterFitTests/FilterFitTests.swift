//
//  FilterFitTests.swift
//  FilterFitTests
//
//  Created by Bryan on 2/13/26.
//

import Foundation
import Testing
@testable import FilterFit

@MainActor
struct FilterFitTests {

    @Test func servicePlanReflectsMileageAndUsage() async throws {
        let vehicle = VehicleSpec(
            id: "2011|Toyota|Camry|Base|3.5L V6",
            year: 2011,
            make: "Toyota",
            model: "Camry",
            trim: "Base",
            engine: "3.5L V6"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.servicePlan")!)

        model.updateServiceProfile(
            VehicleServiceProfile(
                currentMileage: 62000,
                lastOilChangeMileage: 58000,
                annualMileage: 12000,
                drivingPattern: .severe,
                climate: .hot
            ),
            for: vehicle
        )

        let plan = model.servicePlan(for: vehicle)

        #expect(plan.intervalMiles == 3500)
        #expect(plan.nextDueMileage == 61500)
        #expect(plan.milesRemaining == 0)
        #expect(plan.urgencyLabel == "Due now")
    }

    @Test func oilRecommendationsIncludeOEMCrossReferences() async throws {
        let vehicle = VehicleSpec(
            id: "2017|Toyota|Camry|LE|2.5L",
            year: 2017,
            make: "Toyota",
            model: "Camry",
            trim: "LE",
            engine: "2.5L"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.crossReferences")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let oem = try #require(recommendations.first { $0.brand == "OEM" })
        let wix = try #require(recommendations.first { $0.brand == "WIX" })

        #expect(oem.crossReferences.contains("WIX 51348"))
        #expect(!wix.crossReferences.contains("WIX 51348"))
        #expect(wix.crossReferences.contains("OEM 90915-YZZF2"))
    }

    @Test func userValidatedCamryV6CrossReferencesAreShownAcrossOilBrands() async throws {
        let vehicle = VehicleSpec(
            id: "2011|Toyota|Camry|Base|3.5L V6",
            year: 2011,
            make: "Toyota",
            model: "Camry",
            trim: "Base",
            engine: "3.5L V6"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.camryV6CrossReferences")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let mobil = try #require(recommendations.first { $0.brand == "Mobil 1" })
        let purolator = try #require(recommendations.first { $0.brand == "Purolator" })

        #expect(mobil.filterModel == "M1C-251A")
        #expect(mobil.crossReferences.contains("Purolator PL25608"))
        #expect(purolator.filterModel == "PL25608 (alts: PBL25608, L25608)")
        #expect(purolator.crossReferences.contains("Mobil 1 M1C-251A"))
    }

    @Test func engineSpecificOilLookupDoesNotBorrowDifferentCamryEngineParts() async throws {
        let vehicle = VehicleSpec(
            id: "2011|Toyota|Camry|Base|3.5L V6",
            year: 2011,
            make: "Toyota",
            model: "Camry",
            trim: "Base",
            engine: "3.5L V6"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.camryV6DoesNotBorrowI4")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let oem = try #require(recommendations.first { $0.brand == "OEM" })
        let wix = try #require(recommendations.first { $0.brand == "WIX" })

        #expect(model.parts(for: vehicle, category: .oilFilter).isEmpty)
        #expect(oem.filterModel == nil)
        #expect(wix.filterModel == nil)
        #expect(!oem.crossReferences.contains("WIX 51348"))
        #expect(!wix.crossReferences.contains("OEM 90915-YZZF2"))
    }

    @Test func broadCamryOilReferencesDoNotLeakIntoUnseededNewerTrims() async throws {
        let vehicle = VehicleSpec(
            id: "2024|Toyota|Camry|Hybrid XSE|2.5L Hybrid I4",
            year: 2024,
            make: "Toyota",
            model: "Camry",
            trim: "Hybrid XSE",
            engine: "2.5L Hybrid I4"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.newerCamryNoBroadOilLeak")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let oem = try #require(recommendations.first { $0.brand == "OEM" })
        let wix = try #require(recommendations.first { $0.brand == "WIX" })

        #expect(oem.filterModel == nil)
        #expect(wix.filterModel == nil)
        #expect(oem.crossReferences.isEmpty)
        #expect(wix.crossReferences.isEmpty)
    }

    @Test func knownOilRecommendationsLinkDirectlyToCrossReferenceSearch() async throws {
        let vehicle = VehicleSpec(
            id: "2011|Toyota|Camry|Base|3.5L V6",
            year: 2011,
            make: "Toyota",
            model: "Camry",
            trim: "Base",
            engine: "3.5L V6"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.crossReferenceLinks")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let purolator = try #require(recommendations.first { $0.brand == "Purolator" })
        let crossReferenceOffer = try #require(purolator.merchants.first { $0.id == "oil-filter-cross-reference" })

        #expect(crossReferenceOffer.url.absoluteString == "https://www.oilfilter-crossreference.com/search/PL25608")
    }

    @Test func crossReferenceRecommendationsExcludePromotionsAndShoppingOffers() async throws {
        let vehicle = VehicleSpec(
            id: "2011|Toyota|Camry|Base|3.5L V6",
            year: 2011,
            make: "Toyota",
            model: "Camry",
            trim: "Base",
            engine: "3.5L V6"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.crossReferenceNoPromos")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let purolator = try #require(recommendations.first { $0.brand == "Purolator" })
        let merchantIDs = Set(purolator.merchants.map(\.id))

        #expect(merchantIDs.contains("oil-filter-cross-reference"))
        #expect(!purolator.merchants.contains { $0.isAffiliate })
        #expect(!merchantIDs.contains("amazon-affiliate"))
        #expect(!merchantIDs.contains("ebay"))
        #expect(!merchantIDs.contains("outlet-deals-affiliate"))
        #expect(!merchantIDs.contains("giftcards-affiliate"))
        #expect(!merchantIDs.contains("subscribe-save-auto35-affiliate"))
    }

    @Test func promotionalLinksExcludePaidSearchClickIDs() async throws {
        let dirtyAffiliateURL = URL(string: "https://example.com/deal?offer=1&gclid=creator-paid-search&MSCLKID=bing-paid-search&wbraid=google-paid-search")!
        let affiliateOffer = MerchantOffer(
            id: "test-affiliate",
            merchant: "Test Merchant",
            subtitle: "Affiliate",
            url: dirtyAffiliateURL,
            isAffiliate: true
        )
        let deal = DealRecord(
            id: UUID(),
            timestamp: Date(),
            title: "Test discount",
            category: nil,
            merchant: "Test Merchant",
            url: dirtyAffiliateURL,
            note: "Affiliate discount",
            isAmazonFirst: false
        )
        let lookupSource = LiveLookupSource(
            id: "test-affiliate-source",
            title: "Affiliate Source",
            subtitle: "Primary shopping path via affiliate link",
            url: dirtyAffiliateURL
        )

        #expect(affiliateOffer.url.queryParameterNames == ["offer"])
        #expect(deal.url.queryParameterNames == ["offer"])
        #expect(lookupSource.url.queryParameterNames == ["offer"])

        let vehicle = VehicleSpec(
            id: "2024|Tesla|Model 3|Base|Electric",
            year: 2024,
            make: "Tesla",
            model: "Model 3",
            trim: "Base",
            engine: "Electric"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.noPaidSearchClickIDs")!)
        let affiliateOfferURLs = FilterCategory.allCases
            .flatMap { model.filterRecommendations(for: vehicle, category: $0) }
            .flatMap(\.merchants)
            .filter(\.isAffiliate)
            .map(\.url)
        let promotionalLookupURLs = FilterCategory.allCases
            .flatMap { model.categoryLookupSources(for: vehicle, category: $0) }
            .filter { source in
                [source.id, source.title, source.subtitle].joined(separator: " ").localizedCaseInsensitiveContains("affiliate")
            }
            .map(\.url)
        let dealURLs = model.amazonFirstDeals().map(\.url)
        let urls = affiliateOfferURLs + promotionalLookupURLs + dealURLs + [
            ExternalLinks.ebayCoupon,
            ExternalLinks.comfrtKlaire11,
            ExternalLinks.giftcards,
            ExternalLinks.subscribeSaveAuto35,
            ExternalLinks.outletDeals
        ]

        #expect(!urls.isEmpty)
        #expect(ExternalLinks.comfrtKlaire11.absoluteString == "https://comfrt.com/KLAIRE11")
        #expect(urls.allSatisfy { !$0.hasPaidSearchClickID })
    }

    @Test func oilLookupSourcesIncludeBobIsTheOilGuyEducationLinks() async throws {
        let vehicle = VehicleSpec(
            id: "2017|Toyota|Camry|LE|2.5L",
            year: 2017,
            make: "Toyota",
            model: "Camry",
            trim: "LE",
            engine: "2.5L"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.bitogLinks")!)

        let sources = model.oilLookupSources(for: vehicle)
        let university = try #require(sources.first { $0.id == "bitog-university" })
        let analysis = try #require(sources.first { $0.id == "bitog-analysis" })
        let confidence = model.confidence(for: university, vehicle: vehicle)

        #expect(university.url.absoluteString == "https://bobistheoilguy.com/motor-oil-101/")
        #expect(analysis.url.absoluteString == "https://bobistheoilguy.com/category/analysis/")
        #expect(confidence.rationale.contains("Oil education and community reference"))
    }

    @Test func selectorOffersKnownSubmodelsForCommonVehicles() async throws {
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.submodels")!)

        let f150Trims = model.trimOptions(year: 2018, make: "Ford", model: "F-150")
        let raptorEngines = model.engineOptions(year: 2018, make: "Ford", model: "F-150", trim: "Raptor")
        let accordHybridEngines = model.engineOptions(year: 2020, make: "Honda", model: "Accord", trim: "Hybrid EX-L")

        #expect(f150Trims.first == "Base")
        #expect(f150Trims.contains("XLT"))
        #expect(f150Trims.contains("Lariat"))
        #expect(f150Trims.contains("Raptor"))
        #expect(raptorEngines == ["3.5L High Output EcoBoost V6"])
        #expect(accordHybridEngines == ["2.0L Hybrid I4"])
    }

    @Test func truckTrimEngineTablesDriveOilFilterSpecificity() async throws {
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.truckFitmentTables")!)
        let silveradoEngines = model.engineOptions(year: 2020, make: "Chevrolet", model: "Silverado 1500", trim: "LT")
        let sierraEngines = model.engineOptions(year: 2023, make: "GMC", model: "Sierra 1500", trim: "AT4X")
        let silveradoTurbo = VehicleSpec(
            id: "2020|Chevrolet|Silverado 1500|LT|2.7L Turbo I4",
            year: 2020,
            make: "Chevrolet",
            model: "Silverado 1500",
            trim: "LT",
            engine: "2.7L Turbo I4"
        )
        let sierraV8 = VehicleSpec(
            id: "2023|GMC|Sierra 1500|AT4X|6.2L EcoTec3 V8",
            year: 2023,
            make: "GMC",
            model: "Sierra 1500",
            trim: "AT4X",
            engine: "6.2L EcoTec3 V8"
        )

        let silveradoACDelco = try #require(model.filterRecommendations(for: silveradoTurbo, category: .oilFilter).first { $0.brand == "ACDelco" })
        let sierraACDelco = try #require(model.filterRecommendations(for: sierraV8, category: .oilFilter).first { $0.brand == "ACDelco" })

        #expect(silveradoEngines.contains("2.7L Turbo I4"))
        #expect(silveradoEngines.contains("3.0L Duramax Diesel"))
        #expect(sierraEngines == ["6.2L EcoTec3 V8"])
        #expect(silveradoACDelco.filterModel == "PF66")
        #expect(sierraACDelco.filterModel == "PF63E")
    }

    @Test func expandedTrimEngineTablesAvoidBroadYearBuckets() async throws {
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.expandedTrimEngineTables")!)

        let f1502016Trims = model.trimOptions(year: 2016, make: "Ford", model: "F-150")
        let f1502016XL = model.engineOptions(year: 2016, make: "Ford", model: "F-150", trim: "XL")
        let f1502023Limited = model.engineOptions(year: 2023, make: "Ford", model: "F-150", trim: "Limited")
        let crvLX = model.engineOptions(year: 2020, make: "Honda", model: "CR-V", trim: "LX")
        let crvEX = model.engineOptions(year: 2020, make: "Honda", model: "CR-V", trim: "EX")
        let rav4Prime = model.engineOptions(year: 2023, make: "Toyota", model: "RAV4", trim: "Prime XSE")
        let ramTRX = model.engineOptions(year: 2022, make: "Ram", model: "1500", trim: "TRX")

        #expect(!f1502016Trims.contains("Raptor"))
        #expect(!f1502016XL.contains("3.3L Ti-VCT V6"))
        #expect(f1502023Limited == ["3.5L PowerBoost Hybrid V6"])
        #expect(crvLX == ["2.4L I4"])
        #expect(crvEX == ["1.5T I4"])
        #expect(rav4Prime == ["2.5L Plug-In Hybrid I4"])
        #expect(ramTRX == ["6.2L Supercharged HEMI V8"])
    }

    @Test func expandedBrandTrimTablesNarrowPerformanceHybridAndTurboEngines() async throws {
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.expandedBrandTrimTables")!)

        let altimaSR = model.engineOptions(year: 2022, make: "Nissan", model: "Altima", trim: "SR")
        let outbackWilderness = model.engineOptions(year: 2023, make: "Subaru", model: "Outback", trim: "Wilderness")
        let sonataNLine = model.engineOptions(year: 2022, make: "Hyundai", model: "Sonata", trim: "N Line")
        let k5GT = model.engineOptions(year: 2023, make: "Kia", model: "K5", trim: "GT")
        let wrangler4xe = model.engineOptions(year: 2024, make: "Jeep", model: "Wrangler", trim: "4xe Rubicon")
        let grandCherokeeTrackhawk = model.engineOptions(year: 2021, make: "Jeep", model: "Grand Cherokee", trim: "Trackhawk")
        let cx5Turbo = model.engineOptions(year: 2023, make: "Mazda", model: "CX-5", trim: "Turbo Signature")
        let jettaGLI = model.engineOptions(year: 2024, make: "Volkswagen", model: "Jetta", trim: "GLI Autobahn")

        #expect(altimaSR.contains("2.0L VC-Turbo I4"))
        #expect(outbackWilderness == ["2.4L Turbo Boxer H4"])
        #expect(sonataNLine == ["2.5L Turbo I4"])
        #expect(k5GT == ["2.5L Turbo I4"])
        #expect(wrangler4xe == ["2.0L Turbo Plug-In Hybrid I4"])
        #expect(grandCherokeeTrackhawk == ["6.2L Supercharged HEMI V8"])
        #expect(cx5Turbo == ["2.5L Turbo Skyactiv-G I4"])
        #expect(jettaGLI == ["2.0L Turbo I4"])
    }

    @Test func oilResultsCanBeLimitedToOneBrandForFasterLookup() async throws {
        let vehicle = VehicleSpec(
            id: "2018|Ford|F-150|XLT|3.5 EcoBoost",
            year: 2018,
            make: "Ford",
            model: "F-150",
            trim: "XLT",
            engine: "3.5 EcoBoost"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.singleBrandOilLookup")!)

        let local = model.filterRecommendations(for: vehicle, category: .oilFilter, limitingToBrand: "Motorcraft")
        let resolved = await model.filterRecommendationsFromSearch(for: vehicle, category: .oilFilter, limitingToBrand: "Motorcraft")

        #expect(model.oilFilterBrandOptions().contains("Motorcraft"))
        #expect(!local.isEmpty)
        #expect(local.allSatisfy { $0.brand == "Motorcraft" })
        #expect(resolved.allSatisfy { $0.brand == "Motorcraft" })
        #expect(resolved.first?.filterModel == "FL-500S")
    }

    @Test func moreEngineSensitiveSubmodelTablesNarrowFilterRelevantEngines() async throws {
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.engineSensitiveSubmodels")!)

        let explorerST = model.engineOptions(year: 2023, make: "Ford", model: "Explorer", trim: "ST")
        let escapePlugin = model.engineOptions(year: 2023, make: "Ford", model: "Escape", trim: "Plug-In Hybrid Titanium")
        let equinoxDiesel = model.engineOptions(year: 2019, make: "Chevrolet", model: "Equinox", trim: "Premier")
        let chargerHellcat = model.engineOptions(year: 2021, make: "Dodge", model: "Charger", trim: "SRT Hellcat")
        let challengerScatPack = model.engineOptions(year: 2022, make: "Dodge", model: "Challenger", trim: "R/T Scat Pack")
        let lexusRX500h = model.engineOptions(year: 2024, make: "Lexus", model: "RX", trim: "RX 500h F Sport Performance")
        let acuraRDX = model.engineOptions(year: 2024, make: "Acura", model: "RDX", trim: "A-Spec Advance")

        #expect(explorerST == ["3.0L EcoBoost V6"])
        #expect(escapePlugin == ["2.5L Plug-In Hybrid I4"])
        #expect(equinoxDiesel.contains("1.6L Turbo Diesel I4"))
        #expect(chargerHellcat == ["6.2L Supercharged HEMI V8"])
        #expect(challengerScatPack == ["6.4L HEMI V8"])
        #expect(lexusRX500h == ["2.4L Turbo Hybrid I4"])
        #expect(acuraRDX == ["2.0L Turbo I4"])
    }

    @Test func fordOilRecommendationsIncludeMotorcraftSupport() async throws {
        let vehicle = VehicleSpec(
            id: "2018|Ford|F-150|XLT|3.5 EcoBoost",
            year: 2018,
            make: "Ford",
            model: "F-150",
            trim: "XLT",
            engine: "3.5 EcoBoost"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.motorcraft")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let motorcraft = try #require(recommendations.first { $0.brand == "Motorcraft" })
        let officialLink = try #require(motorcraft.merchants.first { $0.id == "motorcraft-ford-parts" })
        let sources = model.oilLookupSources(for: vehicle)

        #expect(motorcraft.filterModel == "FL-500S")
        #expect(officialLink.url.absoluteString == "https://parts.ford.com/shop/en/us/filters/oil-filters")
        #expect(sources.contains { $0.id == "motorcraft" })
    }

    @Test func oilRecommendationsIncludeACDelcoSupport() async throws {
        let vehicle = VehicleSpec(
            id: "2017|Toyota|Camry|LE|2.5L",
            year: 2017,
            make: "Toyota",
            model: "Camry",
            trim: "LE",
            engine: "2.5L"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.acdelco")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let acdelco = try #require(recommendations.first { $0.brand == "ACDelco" })
        let officialLink = try #require(acdelco.merchants.first { $0.id == "acdelco-gm-parts" })
        let sources = model.oilLookupSources(for: vehicle)

        #expect(officialLink.url.absoluteString == "https://www.gmparts.com/parts/filters/oil")
        #expect(sources.contains { $0.id == "acdelco" })
    }

    @Test func purolatorOilRecommendationsIncludeEnhancedOfficialLookupLinks() async throws {
        let vehicle = VehicleSpec(
            id: "2011|Toyota|Camry|Base|3.5L V6",
            year: 2011,
            make: "Toyota",
            model: "Camry",
            trim: "Base",
            engine: "3.5L V6"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.purolatorEnhanced")!)

        let recommendations = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let purolator = try #require(recommendations.first { $0.brand == "Purolator" })
        let merchantIDs = Set(purolator.merchants.map(\.id))
        let sources = model.oilLookupSources(for: vehicle)

        #expect(purolator.filterModel == "PL25608 (alts: PBL25608, L25608)")
        #expect(merchantIDs.contains("purolator-finder"))
        #expect(merchantIDs.contains("purolator-oil-filters"))
        #expect(merchantIDs.contains("purolator-boss"))
        #expect(merchantIDs.contains("purolator-one"))
        #expect(sources.contains { $0.id == "purolator-finder" })
    }

    @Test func ecogardRecommendationsCoverOilCabinAndEngineFilters() async throws {
        let vehicle = VehicleSpec(
            id: "2017|Toyota|Camry|LE|2.5L",
            year: 2017,
            make: "Toyota",
            model: "Camry",
            trim: "LE",
            engine: "2.5L"
        )
        let model = AppModel(defaults: UserDefaults(suiteName: "FilterFitTests.ecogard")!)

        let oil = model.filterRecommendations(for: vehicle, category: .oilFilter)
        let cabin = model.filterRecommendations(for: vehicle, category: .cabinAirFilter)
        let engine = model.filterRecommendations(for: vehicle, category: .engineAirFilter)
        let oilEcoGard = try #require(oil.first { $0.brand == "EcoGard" })
        let cabinEcoGard = try #require(cabin.first { $0.brand == "EcoGard" })
        let engineEcoGard = try #require(engine.first { $0.brand == "EcoGard" })

        #expect(oilEcoGard.merchants.contains { $0.id == "ecogard-catalog" })
        #expect(cabinEcoGard.merchants.contains { $0.id == "ecogard-catalog" })
        #expect(engineEcoGard.merchants.contains { $0.id == "ecogard-catalog" })
        #expect(model.oilLookupSources(for: vehicle).contains { $0.id == "ecogard-oil" })
        #expect(model.cabinLookupSources(for: vehicle).contains { $0.id == "ecogard-cabin" })
        #expect(model.categoryLookupSources(for: vehicle, category: .engineAirFilter).contains { $0.id == "ecogard-engine-air" })
    }

}

private extension URL {
    var queryParameterNames: Set<String> {
        Set(URLComponents(url: self, resolvingAgainstBaseURL: false)?.queryItems?.map { $0.name } ?? [])
    }

    var hasPaidSearchClickID: Bool {
        !queryParameterNames
            .map { $0.lowercased() }
            .filter { ExternalLinks.paidSearchClickIDQueryItemNames.contains($0) }
            .isEmpty
    }
}
