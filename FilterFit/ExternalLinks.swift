import Foundation

enum ExternalLinks {
    static let purolatorFinder = URL(string: "https://www.purolatornow.com/en/part-finder.html")!
    static let mobilOilFilters = URL(string: "https://www.mobil.com/en/lubricants/for-personal-vehicles/our-products/oil-filters")!
    static let framFinder = URL(string: "https://www.fram.com/parts-search")!
    static let wixFinder = URL(string: "https://www.wixfilters.com/en-us/filter-finder.html")!
    static let oilFilterCrossRef = URL(string: "https://www.oilfilter-crossreference.com/")!

    // STP — filters built by Champion Laboratories (First Brands Group).
    static let stpProducts = URL(string: "https://www.stp.com/en-us/products")!

    // Premium Guard / PG Filters, and its sibling brand ECOGARD.
    static let premiumGuardCatalog = URL(string: "https://www.pgfilters.com/product-catalog/")!
    static let premiumGuardOilFilters = URL(string: "https://www.pgfilters.com/products/filters/oil-filters/")!
    static let premiumGuardEngineAirFilters = URL(string: "https://www.pgfilters.com/products/filters/engine-air-filters/")!
    static let premiumGuardCabinAirFilters = URL(string: "https://www.pgfilters.com/products/filters/cabin-air-filters/")!
    static let ecogardFilters = URL(string: "https://ecogard.com/automotive-filters/")!

    /// The Premium Guard product page for a filter category, falling back to the
    /// part look-up for categories PG does not publish a line page for.
    static func premiumGuardLine(for category: FilterCategory) -> URL {
        switch category {
        case .oilFilter:        return premiumGuardOilFilters
        case .engineAirFilter:  return premiumGuardEngineAirFilters
        case .cabinAirFilter:   return premiumGuardCabinAirFilters
        case .wiperBlades:      return premiumGuardCatalog
        case .tires:            return premiumGuardCatalog
        }
    }

    // Tires. NTB is a CJ Affiliate partner, so the click URL carries the
    // publisher and offer ids and must be used verbatim — rewriting or adding
    // query parameters breaks attribution. The 1x1 impression pixel that ships
    // alongside it is a web-page mechanism with nothing to do in a native app,
    // so it is deliberately not reproduced here.
    static let ntbTires = URL(string: "https://www.kqzyfj.com/click-101570046-15764591")!

    // Advertisement link (opens in Safari)
    static let ebayCoupon = URL(string: "https://www.ebay.com/e/p&a/p-a-coupon-021126?mkcid=1&mkrid=711-53200-19255-0&siteid=0&campid=5339142307&toolid=20014&customid=&mkevt=1")!

    // Amazon referral base (you provided). Use for outbound Amazon links.
    static let amazonReferralBase = URL(string: "https://amzn.to/4raA7hi")!

    // Referrals
    static let tessieReferral = URL(string: "https://share.tessie.com/M3m37jU8N0b")!

    // Accessories / Shops
    static let evBase = URL(string: "https://www.evbase.com?sca_ref=9481743.pPgJrlY92f")!
    static let starlinkReferral = URL(string: "https://starlink.com/residential?referral=RC-4509047-46429-69")!
    static let lectronChargeAdapters = URL(string: "https://www.awin1.com/cread.php?awinmid=91891&awinaffid=2625306")!
    static let basenor = URL(string: "https://www.basenor.com/?ref=xuchcxko")!
    static let tSportline = URL(string: "https://tsportline.com?sca_ref=9830647.pqBEvt1iTi8Kekf&utm_source=uppa&utm_medium=0&utm_campaign=0")!
    static let diyWrapClub = URL(string: "https://www.diywrapclub.com/SFP6WB4X")!
    static let evDance = URL(string: "https://www.awin1.com/cread.php?awinmid=67740&awinaffid=2625306")!
    static let oedroParts = URL(string: "https://www.awin1.com/cread.php?awinmid=28349&awinaffid=2625306")!
    static let teslaReferral = URL(string: "https://www.tesla.com/referral/bryan627261")!
    static let threeWLiners = URL(string: "https://3wlinerscom.sjv.io/6yB3QN")!
    static let bluettiAmazon = URL(string: "https://amzn.to/3O4GODa")!

    static func webSearch(_ query: String) -> URL {
        var components = URLComponents(string: "https://www.google.com/search")!
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        return components.url!
    }

    /// Deep-links to oilfilter-crossreference.com's search for a given model.
    static func oilFilterCrossReferenceSearch(model: String) -> URL {
        let cleaned = model.trimmingCharacters(in: .whitespacesAndNewlines)
        let encoded = cleaned.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? cleaned
        return URL(string: "https://www.oilfilter-crossreference.com/search/\(encoded)") ?? oilFilterCrossRef
    }

    static func sourceSearch(domain: String, query: String) -> URL {
        var components = URLComponents(string: "https://duckduckgo.com/")!
        components.queryItems = [URLQueryItem(name: "q", value: "site:\(domain) \(query)")]
        return components.url!
    }
}
