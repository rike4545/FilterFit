import Foundation

enum ExternalLinks {
    static let purolatorFinder = URL(string: "https://www.purolatornow.com/en/part-finder.html")!
    static let mobilOilFilters = URL(string: "https://www.mobil.com/en/lubricants/for-personal-vehicles/our-products/oil-filters")!
    static let mobilOilFinder = URL(string: "https://www.mobil.com/en/lubricants/what-to-buy/find-the-right-motor-oil")!
    static let framFinder = URL(string: "https://www.fram.com/parts-search")!
    static let wixFinder = URL(string: "https://www.wixfilters.com/en-us/filter-finder.html")!
    static let knFilterFinder = URL(string: "https://www.knfilters.com/oil-filters/search-by-manufacturer")!
    static let oreillyFilters = URL(string: "https://www.oreillyauto.com/shop/b/filters/a33cc96e8cbd")!
    static let oilFilterCrossRef = URL(string: "https://www.oilfilter-crossreference.com/")!

    // Educational guides (community references)
    static let oilGuyChartsCalculators = URL(string: "https://bobistheoilguy.com/category/charts-calculators/")!
    static let oilGuyAirFiltration = URL(string: "https://bobistheoilguy.com/category/air-filtration/")!

    // In-app feedback survey
    static let feedbackSurvey = URL(string: "https://forms.gle/x8MxnGUhsFeUzJb59")!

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
