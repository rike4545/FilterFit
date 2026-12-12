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
    /// Catalogues run by the brand or by its cross-reference, not by a store.
    private static let catalogIDs: Set<String> = ["crossref-all", "ecogard"]

    /// The brand's own page from a card's merchants: its finder first, then a
    /// catalogue. OEM uses only its genuine-parts store, since a retailer is not a
    /// stand-in for it.
    static func pick(from merchants: [MerchantOffer], brand: String) -> MerchantOffer? {
        if brand == "OEM" {
            return merchants.first { $0.id == "oem-parts" }
        }
        return merchants.first { $0.id.contains("finder") }
            ?? merchants.first { catalogIDs.contains($0.id) }
    }
}
