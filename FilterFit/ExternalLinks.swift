import Foundation

enum ExternalLinks {
    /// FilterFit's page in the iOS Settings app, where notifications are switched on or off.
    static let appSettings = URL(string: "app-settings:")!
    static let purolatorFinder = URL(string: "https://www.purolatornow.com/en/part-finder.html")!
    static let mobilOilFilters = URL(string: "https://www.mobil.com/en/lubricants/for-personal-vehicles/our-products/oil-filters")!
    static let mobilOilFinder = URL(string: "https://www.mobil.com/en/lubricants/what-to-buy/find-the-right-motor-oil")!
    static let framFinder = URL(string: "https://www.fram.com/parts-search")!
    static let wixFinder = URL(string: "https://www.wixfilters.com/en-us/filter-finder.html")!
    static let knFilterFinder = URL(string: "https://www.knfilters.com/oil-filters/search-by-manufacturer")!
    static let knVehicleFinder = URL(string: "https://www.knfilters.com/vehicle-search")!
    static let oreillyFilters = URL(string: "https://www.oreillyauto.com/shop/b/filters/a33cc96e8cbd")!
    static let napaFilterFinder = URL(string: "https://napa-filters.com/filter-lookup")!
    static let champLabsSearch = URL(string: "https://champfiltration.com/multi-part-search/")!
    static let baldwinFilterFinder = URL(string: "https://www.baldwinfilters.com/us/en/filter-finder.html")!
    static let pennzoilFilterSelector = URL(string: "https://www.pennzoil.com/en_us/filter-selector.html")!
    static let interfilCatalog = URL(string: "https://interfil.com/en/product-catalog/")!
    static let amsoilFilterCrossRef = URL(string: "https://www.amsoil.com/w/amsoillookups/masterfiltercrossref.aspx")!
    static let luberFinerFilters = URL(string: "https://luberfiner.com/")!

    // Wiper blade finders
    static let rainXBladeFinder = URL(string: "https://www.rainx.com/blade-size-finder/")!
    static let boschWiperBlades = URL(string: "https://www.boschautoparts.com/g/wiper-blades")!
    static let michelinWiperFinder = URL(string: "https://us.michelin-lifestyle.com/en/promotions/wiper-blades/wiper-blade-results")!
    static let findMyWipers = URL(string: "https://www.findmywipers.com/")!

    // EcoGard / Premium Guard filter catalog
    static let ecogardCatalog = URL(string: "https://ecogard.com/filter-lookup-search-catalog/")!

    // Genuine OEM parts retailers
    static let moparOnlineParts = URL(string: "https://www.moparonlineparts.com/")!
    static let toyotaGenuineParts = URL(string: "https://autoparts.toyota.com/")!
    static let motorcraftParts = URL(string: "https://www.ford.com/support/category/motorcraft/products/")!
    static let hyundaiGenuineParts = URL(string: "https://hyundai.oempartsonline.com/")!
    static let gmGenuineParts = URL(string: "https://www.gmparts.com/")!

    /// The official genuine-parts store for a make, if we have one. Covers the
    /// brands these retailers actually supply (Toyota family; Stellantis/Mopar;
    /// Ford/Motorcraft).
    static func oemPartsFinder(make: String) -> URL? {
        switch make.lowercased() {
        case "toyota", "scion":
            return toyotaGenuineParts
        case "chrysler", "dodge", "jeep", "ram", "fiat":
            return moparOnlineParts
        case "ford", "lincoln", "mercury":
            return motorcraftParts
        case "hyundai":
            return hyundaiGenuineParts
        case "chevrolet", "gmc", "buick", "cadillac", "pontiac", "saturn", "oldsmobile":
            return gmGenuineParts
        default:
            return nil
        }
    }
    static let oilFilterCrossRef = URL(string: "https://www.oilfilter-crossreference.com/")!

    // Educational guides (community references)
    static let oilGuyChartsCalculators = URL(string: "https://bobistheoilguy.com/category/charts-calculators/")!
    static let oilGuyAirFiltration = URL(string: "https://bobistheoilguy.com/category/air-filtration/")!
    static let motorcycleFilterCrossRef = URL(string: "https://motorcycleinfo.calsci.com/FilterXRef.html")!
    static let pqiaOilTesting = URL(string: "https://pqia.org/")!

    // Third-party archives of factory service manuals. Neither site names its
    // operator or the license behind the manuals, so these are reference links
    // only, not endorsements of the sources.
    static let charmManuals = URL(string: "https://charm.li/")!
    static let lemonManuals = URL(string: "https://lemon-manuals.la/")!

    // MARK: Powersports (motorcycle / ATV / UTV)
    //
    // The automotive finders above do not carry powersports fitment, so a
    // motorcycle lookup needs its own sources. Each was checked to resolve
    // rather than taken from a list: a dead link in a results screen is worse
    // than no link, because it reads as the app being broken.

    /// Hiflofiltro's catalogue. The primary powersports filter brand, and the
    /// only verified source here that searches by make, model and engine size
    /// rather than making the reader scan a table. Its vehicle filter covers
    /// Motorcycle, Scooter, ATV, Side X Side and Marine, and it also resolves
    /// a bare Hiflo number (HF303 oil, HFA1112 air, HFF4012 fuel).
    static let hiflofiltroCatalogue = URL(string: "https://www.hiflofiltro.com/catalogue/")!

    /// Rocky Mountain ATV/MC — a powersports retailer with per-machine
    /// fitment, used for the buy path where the automotive retailers have no
    /// listing at all.
    static let rockyMountainATVMC = URL(string: "https://www.rockymountainatvmc.com/")!

    // In-app feedback survey
    static let feedbackSurvey = URL(string: "https://qualtricsxmm8q5gxrhq.qualtrics.com/jfe/form/SV_1TvkCrIKgaEYHPM")!

    // App Store lookup for the update checker. The request carries only the bundle ID.
    static let appStoreLookup = URL(string: "https://itunes.apple.com/lookup")!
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
        case .fuelFilter, .transmissionFilter:
            return premiumGuardCatalog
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

    // SimpleTire, carrying a promo code rather than tracking parameters: the
    // code is what attributes the sale, so the URL stays the plain storefront.
    static let simpleTire = URL(string: "https://simpletire.com")!

    // TeslaFi referral and discount links, collected on a Linktree page. The
    // page is the referral target itself, so it is used as given rather than
    // unwrapped to whatever it points at — the individual links behind it carry
    // their own codes and can change without this app knowing.
    static let teslaFiLinks = URL(string: "https://linktr.ee/teslafi")!

    // Advertisement link (opens in Safari)
    static let ebayCoupon = URL(string: "https://www.ebay.com/e/p&a/p-a-coupon-021126?mkcid=1&mkrid=711-53200-19255-0&siteid=0&campid=5339142307&toolid=20014&customid=&mkevt=1")!

    // Amazon referral base (you provided). Use for outbound Amazon links.
    static let amazonReferralBase = URL(string: "https://amzn.to/4raA7hi")!

    /// A direct Amazon affiliate product link for an exact filter part number,
    /// when one is on file — so the buy button lands on the precise part the app
    /// recommended (better for the user and for affiliate attribution). Falls back
    /// through to a tagged `amazonSearch` at the call site when nil. Extend as
    /// links are added — a curated product page still converts best.
    static func amazonProductLink(forPartNumber partNumber: String?) -> URL? {
        guard let pn = partNumber?.uppercased() else { return nil }
        // Direct affiliate product links for the exact Mobil 1 filters the app
        // recommends. Order matters: check the more specific M1C-251A before M1-110A.
        if pn.contains("M1C-251A") {
            // Toyota/Lexus Dynamic Force & V6 cartridge.
            return URL(string: "https://www.amazon.com/Mobil-M1C-251A-Extended-Performance-Filter/dp/B0727SRHL8?tag=dealzcode-20&linkCode=sl2&linkId=5cf249b55cde8386289fbbdf2446c4ea")
        }
        if pn.contains("M1-212A") {
            // Ford 2.7-3.5 EcoBoost & 5.0 Coyote.
            return URL(string: "https://www.amazon.com/Mobil-M1-212A-Extended-Performance-Filter/dp/B0784BFHMQ?tag=dealzcode-20&linkCode=sl2&linkId=61b8e644b5f08a3bec58e224316b647a")
        }
        if pn.contains("M1-102A") {
            // Ford small EcoBoost (1.0-2.3L) and other small applications.
            return URL(string: "https://www.amazon.com/Mobil-M1-102A-Extended-Performance-Filter/dp/B071HCB8PC?tag=dealzcode-20&linkCode=sl2&linkId=44b25477a264c22816854c6ecfbcf22b")
        }
        if pn.contains("M1-108A") {
            // Mazda Skyactiv-G and other small spin-on applications.
            return URL(string: "https://www.amazon.com/Mobil-M1-108A-Extended-Performance-Filter/dp/B07118HQ3V?tag=dealzcode-20&linkCode=sl2&linkId=1daebebe095878b87bbe5254aecfbdaa")
        }
        if pn.contains("M1-110A") {
            // Toyota/Honda spin-on — the app's most-recommended filter.
            return URL(string: "https://www.amazon.com/Mobil-M1-110A-Extended-Performance-Filter/dp/B0727SCP22?tag=dealzcode-20&linkCode=sl2&linkId=c3279c44ae8bc7a04cf867c49eccdc8b")
        }
        if pn.contains("90915-YZZF2") || pn.contains("90915-YZZN1") {
            // Genuine Toyota spin-on filter (current 90915-YZZN1 supersedes YZZF2).
            return URL(string: "https://www.amazon.com/Toyota-Genuine-Filter-90915-YZZN1-Engine/dp/B0DVV74BZR?tag=dealzcode-20&linkCode=sl2&linkId=dd87f55039bc7ddcb96d55b5ffb2784d")
        }
        if pn.contains("90915-YZZD3") {
            // Toyota 4.0L V6 (1GR-FE) spin-on (4Runner, Tacoma V6, FJ Cruiser).
            return URL(string: "https://www.amazon.com/Genuine-90915-YZZD3-APSG-Compatible-vehicles/dp/B0D6ZY8Z2L?tag=dealzcode-20&linkCode=sl2&linkId=99c6d0f0299be45e86330fa27d1da22f")
        }
        if pn.contains("15400-PLM-A02") {
            // Genuine Honda/Acura spin-on (Civic, Accord, CR-V, Pilot, etc.).
            return URL(string: "https://www.amazon.com/Acura-15400-PLM-A02-Engine-Oil-Filter/dp/B00KQWMJ60?tag=dealzcode-20&linkCode=sl2&linkId=b2aac2ac2fd268bc90afa647a65408ef")
        }
        if pn.contains("FL-500S") {
            // Genuine Motorcraft (Ford 2.7-3.5 EcoBoost & 5.0 Coyote).
            return URL(string: "https://www.amazon.com/Motorcraft-FL-500S-Original-Version-Filter/dp/B001KR1BQE?tag=dealzcode-20&linkCode=sl2&linkId=2dddd6f6d86f8d5c4aa1f43b779faa1a")
        }
        if pn.contains("MO-349") {
            // Mopar 68191349AC (Chrysler/Jeep/Dodge/Ram 3.2-3.6 Pentastar V6).
            return URL(string: "https://www.amazon.com/Mopar-68191349AC-Engines-Oil-Filter/dp/B00ED2I8KK?tag=dealzcode-20&linkCode=sl2&linkId=8f264fb6f174e0ae35710bd9e6bfb72b")
        }
        if pn.contains("PF63") {
            // ACDelco PF63/PF63E (GM Gen V V8 & 3.6 V6).
            return URL(string: "https://www.amazon.com/ACDelco-PF63-Professional-Engine-Filter/dp/B004O3WBYW?tag=dealzcode-20&linkCode=sl2&linkId=482d9df7e29ba9d9badc540e4c452dca")
        }
        if pn.contains("PF64") {
            // ACDelco PF64 / UPF64R (GM Ecotec 1.4-2.0 turbo).
            return URL(string: "https://www.amazon.com/ACDelco-Original-Equipment-UPF64R-12743715/dp/B0FYJBFVCD?tag=dealzcode-20&linkCode=sl2&linkId=d076776f33ea78799bed297625fe8cbd")
        }
        if pn.contains("FL-910S") {
            // Genuine Motorcraft (Ford small EcoBoost 1.0-2.3L).
            return URL(string: "https://www.amazon.com/Motorcraft-FL-910S-Oil-Filter/dp/B004A2BCWY?tag=dealzcode-20&linkCode=sl2&linkId=d68c11b457bd77e068831304aa74265e")
        }
        if pn.contains("15208AA15A") {
            // Genuine Subaru boxer spin-on (Outback, Forester, Crosstrek, Ascent).
            return URL(string: "https://www.amazon.com/Subaru-available-Crosstrek-SOA6351520815-803916010/dp/B0BQX1RDFK?tag=dealzcode-20&linkCode=sl2&linkId=0d532c9047dc80c114bce20d04f6ce45")
        }
        if pn.contains("04152-YZZA1") {
            // Genuine Toyota cartridge (Camry/RAV4/Corolla 2.0/Highlander, Dynamic Force & V6).
            return URL(string: "https://www.amazon.com/Genuine-Toyota-Filter-Gasket-04152-Yzza1/dp/B07985JTSK?tag=dealzcode-20&linkCode=sl2&linkId=2c29d0e8e5bb18f16d8ebf77323283bd")
        }
        if pn.contains("15208-65F0E") {
            // Genuine Nissan 4-cyl spin-on (Altima, Rogue, Sentra).
            return URL(string: "https://www.amazon.com/Genuine-Nissan-15208-65F0E-Oil-Filter/dp/B00HKSM1A2?tag=dealzcode-20&linkCode=sl2&linkId=01d7cf20808e4574dd1cfaf9a636dbe5")
        }
        if pn.contains("PE01-14-302") {
            // Genuine Mazda Skyactiv-G cartridge (1WPE-14-302 supersedes PE01-14-302).
            return URL(string: "https://www.amazon.com/Genuine-Mazda-1WPE-14-302-Filter-Cartridge/dp/B00KWELWOW?tag=dealzcode-20&linkCode=sl2&linkId=a05f7283d9dd88f1829d9e927df037e9")
        }
        return nil
    }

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

    // DIY tools (Amazon)
    static let topdonObd2Scanner = URL(string: "https://amzn.to/4f9sz9X")!
    static let topdonBatteryTester = URL(string: "https://amzn.to/4vZxkKc")!
    static let js3000JumpStarter = URL(string: "https://amzn.to/4vXlGzr")!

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

    /// The Amazon Associates store ID carried by every Amazon link the app
    /// builds, so search fallbacks are attributed exactly like the curated
    /// product links above.
    static let amazonAssociateTag = "dealzcode-20"

    /// A tagged Amazon search. Used whenever there is no curated product page
    /// for a part: a search for the exact part number is both far more useful
    /// than a generic landing page and far more likely to convert, since
    /// Associates credits what the user buys during the session.
    static func amazonSearch(_ query: String) -> URL {
        let cleaned = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return amazonReferralBase }
        var components = URLComponents(string: "https://www.amazon.com/s")!
        components.queryItems = [
            URLQueryItem(name: "k", value: cleaned),
            URLQueryItem(name: "tag", value: amazonAssociateTag)
        ]
        return components.url ?? amazonReferralBase
    }

    /// Part numbers sometimes carry annotations — Purolator resolves to
    /// "PL25608 (alts: PBL25608, L25608)". Only the leading token is a real SKU,
    /// and searching the whole string returns nothing.
    static func primaryPartNumber(_ raw: String) -> String {
        let token = raw.split(whereSeparator: { " (),/".contains($0) }).first.map(String.init) ?? raw
        return token.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// eBay Partner Network campaign, taken from the same account as
    /// `ebayCoupon` so per-result search traffic is attributed too.
    static let ebayCampaignID = "5339142307"

    /// A tagged eBay search. The per-result eBay links previously went through
    /// `sourceSearch`, which is a DuckDuckGo `site:` query — a search engine
    /// instead of eBay, and no campaign ID, so those taps earned nothing.
    static func ebaySearch(_ query: String) -> URL {
        let cleaned = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return ebayCoupon }
        var components = URLComponents(string: "https://www.ebay.com/sch/i.html")!
        components.queryItems = [
            URLQueryItem(name: "_nkw", value: cleaned),
            // Same EPN parameters `ebayCoupon` already uses.
            URLQueryItem(name: "mkcid", value: "1"),
            URLQueryItem(name: "mkrid", value: "711-53200-19255-0"),
            URLQueryItem(name: "siteid", value: "0"),
            URLQueryItem(name: "campid", value: ebayCampaignID),
            URLQueryItem(name: "toolid", value: "20014"),
            URLQueryItem(name: "mkevt", value: "1")
        ]
        return components.url ?? ebayCoupon
    }

    // MARK: Model Data (public NHTSA records)
    //
    // Each builder is also the request the app makes, so the link a person opens is
    // the page the figures came from.

    /// NHTSA owner complaints for one make, model and model year, as JSON.
    static func nhtsaComplaints(make: String, model: String, year: Int) -> URL {
        var components = URLComponents(string: "https://api.nhtsa.gov/complaints/complaintsByVehicle")!
        components.queryItems = [
            URLQueryItem(name: "make", value: make),
            URLQueryItem(name: "model", value: model),
            URLQueryItem(name: "modelYear", value: String(year))
        ]
        return components.url!
    }

    /// NHTSA recall campaigns for one make, model and model year, as JSON.
    static func nhtsaRecalls(make: String, model: String, year: Int) -> URL {
        var components = URLComponents(string: "https://api.nhtsa.gov/recalls/recallsByVehicle")!
        components.queryItems = [
            URLQueryItem(name: "make", value: make),
            URLQueryItem(name: "model", value: model),
            URLQueryItem(name: "modelYear", value: String(year))
        ]
        return components.url!
    }

    /// NHTSA's vPIC decode of one VIN, as JSON. Only letters and digits reach the path.
    static func nhtsaVINPlant(vin: String) -> URL {
        var components = URLComponents(string: "https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/\(VINInput.normalize(vin))")!
        components.queryItems = [URLQueryItem(name: "format", value: "json")]
        return components.url!
    }

    static func sourceSearch(domain: String, query: String) -> URL {
        var components = URLComponents(string: "https://duckduckgo.com/")!
        components.queryItems = [URLQueryItem(name: "q", value: "site:\(domain) \(query)")]
        return components.url!
    }
}
