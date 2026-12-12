//
//  BrandPageOfferTests.swift
//  FilterFitTests
//
//  An "Other brands" row opens the brand's own page. A retailer is never the
//  default, so AutoZone must not stand in for a brand that has no page of its own.
//

import Foundation
import Testing
@testable import FilterFit

struct BrandPageOfferTests {

    private func offer(_ id: String, _ merchant: String, affiliate: Bool = false) -> MerchantOffer {
        MerchantOffer(
            id: id,
            merchant: merchant,
            subtitle: "Test",
            url: URL(string: "https://example.com/\(id)")!,
            isAffiliate: affiliate
        )
    }

    @Test func aBrandsOwnFinderIsChosen() {
        let merchants = [
            offer("amazon-affiliate", "Amazon", affiliate: true),
            offer("autozone", "AutoZone"),
            offer("mobil-oem-finder", "Mobil 1 Finder"),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "Mobil 1")?.id == "mobil-oem-finder")
    }

    @Test func aBrandWithoutItsOwnPageGetsNoLinkNotAutoZone() {
        // STP is sold through AutoZone and has no finder, so its row has no link.
        let merchants = [
            offer("amazon-affiliate", "Amazon", affiliate: true),
            offer("autozone-stp-air", "AutoZone"),
            offer("walmart", "Walmart"),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "STP") == nil)
    }

    @Test func aFinderBeatsTheCrossReferencePage() {
        let merchants = [
            offer("crossref-all", "All Cross-References"),
            offer("fram-finder", "FRAM Finder"),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "FRAM")?.id == "fram-finder")
    }

    @Test func anOilBrandWithoutAFinderUsesTheCrossReferencePage() {
        let merchants = [
            offer("crossref-all", "All Cross-References"),
            offer("autozone", "AutoZone"),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "Bosch")?.id == "crossref-all")
    }

    @Test func aCabinFilterKeepsItsCatalogue() {
        let merchants = [
            offer("ecogard", "EcoGard"),
            offer("autozone", "AutoZone"),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "EcoGard")?.id == "ecogard")
    }

    @Test func anEcoGardCatalogueIsNeverOfferedToAnotherBrand() {
        // A cabin card carries EcoGard's catalogue in its list, so a Bosch or FRAM
        // row must not open EcoGard's site.
        let merchants = [
            offer("amazon-affiliate", "Amazon", affiliate: true),
            offer("ecogard", "EcoGard"),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "Bosch") == nil)
        #expect(BrandPageOffer.pick(from: merchants, brand: "FRAM") == nil)
    }

    @Test func aBoschWiperRowOpensBoschsOwnPage() {
        let merchants = [
            offer("bosch-wiper", "Bosch Wipers"),
            offer("findmywipers", "FindMyWipers"),
            offer("amazon-affiliate", "Amazon", affiliate: true),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "Bosch")?.id == "bosch-wiper")
    }

    @Test func aMichelinWiperRowOpensMichelinsOwnPage() {
        let merchants = [
            offer("michelin-wiper", "Michelin Wipers"),
            offer("amazon-affiliate", "Amazon", affiliate: true),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "Michelin")?.id == "michelin-wiper")
    }

    @Test func aWiperBrandWithoutItsOwnPageGetsNoLink() {
        // Trico has no page in the app. FindMyWipers is a blade-size lookup, not a brand's page.
        let merchants = [
            offer("findmywipers", "FindMyWipers"),
            offer("amazon-affiliate", "Amazon", affiliate: true),
        ]
        #expect(BrandPageOffer.pick(from: merchants, brand: "Trico") == nil)
    }

    @Test func oemOnlyUsesItsGenuinePartsStore() {
        let withStore = [offer("oem-parts", "Genuine Parts"), offer("autozone", "AutoZone")]
        #expect(BrandPageOffer.pick(from: withStore, brand: "OEM")?.id == "oem-parts")

        let withoutStore = [offer("autozone", "AutoZone"), offer("walmart", "Walmart")]
        #expect(BrandPageOffer.pick(from: withoutStore, brand: "OEM") == nil)
    }
}
