//
//  OtherBrandsResolutionTests.swift
//  FilterFitTests
//
//  Covers brands that used to stay in "Other brands" although the app holds a
//  verified number for them: ACDelco and NAPA numbers in the curated interchange,
//  and the Premium Guard part look-up, which is that brand's own page.
//

import Foundation
import Testing
@testable import FilterFit

struct OtherBrandsResolutionTests {

    @Test func acdelcoNumbersResolveFromTheCuratedGroups() {
        #expect(FilterInterchange.partNumber(brand: "ACDelco", oem: "04152-YZZA1", category: .oilFilter) == "PF2259")
        #expect(FilterInterchange.partNumber(brand: "ACDelco", oem: "15400-PLM-A02", category: .oilFilter) == "PF2057")
    }

    @Test func napaNumbersResolveFromTheCuratedGroups() {
        #expect(FilterInterchange.partNumber(brand: "NAPA", oem: "04152-YZZA1", category: .oilFilter) == "7047")
        #expect(FilterInterchange.partNumber(brand: "NAPA", oem: "15400-PLM-A02", category: .oilFilter) == "1356")
    }

    @Test func acdelcoIsNamedACDelcoAmongTheOtherBrands() {
        let siblings = FilterInterchange.siblingParts(excludingBrand: "NAPA", oem: "15400-PLM-A02", category: .oilFilter)
        #expect(siblings.contains { $0.brand == "ACDelco" && $0.partNumber == "PF2057" })
    }

    @Test func premiumGuardPartLookupIsItsBrandPage() {
        let amazon = MerchantOffer(
            id: "amazon-pg-optimal-oilFilter",
            merchant: "Amazon",
            subtitle: "Affiliate",
            url: ExternalLinks.premiumGuardCatalog,
            isAffiliate: true
        )
        let lookup = MerchantOffer(
            id: "pg-part-lookup-optimal-oilFilter",
            merchant: "PG Part Look-Up",
            subtitle: "Official — part number, VIN, or vehicle",
            url: ExternalLinks.premiumGuardCatalog,
            isAffiliate: false
        )
        #expect(BrandPageOffer.pick(from: [amazon, lookup], brand: "Premium Guard")?.merchant == "PG Part Look-Up")
    }
}
