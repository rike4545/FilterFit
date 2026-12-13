//
//  BrandPageOffer.swift
//  FilterFit
//
//  The link an "Other brands" row opens. It is the brand's own page, never a
//  retailer. A brand with no page of its own gets no link, rather than the
//  AutoZone listing that used to be the default.
//

import Foundation

enum BrandPageOffer {
    /// Brand pages whose id does not say "finder": a brand's own wiper catalogue.
    private static let brandPageIDs: Set<String> = ["bosch-wiper", "michelin-wiper"]

    /// Brand pages whose id carries a suffix: Premium Guard's part look-up has one id
    /// per product line and category.
    private static let brandPageIDPrefixes = ["pg-part-lookup-"]

    private static func isBrandPage(_ id: String) -> Bool {
        id.contains("finder") || brandPageIDs.contains(id) || brandPageIDPrefixes.contains { id.hasPrefix($0) }
    }

    /// The brand's own page from a card's merchants: its finder or catalogue page
    /// first, then the cross-reference page. OEM uses only its genuine-parts store,
    /// since a retailer is not a stand-in for it. EcoGard's catalogue is offered
    /// only to EcoGard, never to another brand's row that shares the card's list.
    static func pick(from merchants: [MerchantOffer], brand: String) -> MerchantOffer? {
        if brand == "OEM" {
            return merchants.first { $0.id == "oem-parts" }
        }
        if let page = merchants.first(where: { isBrandPage($0.id) }) {
            return page
        }
        if brand.lowercased().contains("ecogard"),
           let catalogue = merchants.first(where: { $0.id == "ecogard" }) {
            return catalogue
        }
        return merchants.first { $0.id == "crossref-all" }
    }
}
