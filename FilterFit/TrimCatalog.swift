import Foundation

/// Curated, realistic trim levels for popular makes and models so the vehicle
/// picker offers trims that actually exist on the car — instead of a generic
/// "Base / Standard / Sport / Premium / Limited" placeholder that matches almost
/// nothing. Trims are approximate modern (~2015+) lineups; older years vary, so
/// the picker still asks the user to confirm.
enum TrimCatalog {

    /// First model year that the year-agnostic lineups below describe. Older years
    /// without a year-specific entry get no guessed list.
    private static let modernLineupFirstYear = 2015

    /// Realistic trims for a make/model/year, or `nil` when we have no curated
    /// data (the picker then offers only "Unspecified").
    ///
    /// Trims change by generation (e.g. the Civic dropped the DX and gained Sport
    /// and Type R over the years), so year-specific entries are consulted first to
    /// avoid offering a trim that didn't exist for the selected year.
    static func trims(make: String, model: String, year: Int) -> [String]? {
        let makeKey = make.lowercased().trimmingCharacters(in: .whitespaces)
        let modelKey = model.lowercased().trimmingCharacters(in: .whitespaces)

        // 1. Year-specific generation override.
        if let eras = modelTrimsByYear["\(makeKey)|\(modelKey)"],
           let era = eras.first(where: { $0.years.contains(year) }) {
            return era.trims
        }

        // The lists below describe modern lineups. Offering one for an older model
        // year would name trims that did not exist then, so an older year without
        // a year-specific entry above gets no list.
        guard year >= modernLineupFirstYear else { return nil }

        // 2. Exact year-agnostic "make|model" match.
        if let exact = modelTrims["\(makeKey)|\(modelKey)"] { return exact }

        // 3. Base-model prefix match, so a submodel like "Civic Si" or
        //    "Mustang Mach-E" resolves to its base model's trim set.
        for (key, value) in modelTrims {
            let parts = key.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2, parts[0] == makeKey else { continue }
            if modelKey.hasPrefix(parts[1] + " ") { return value }
        }

        // 4. Make-level default — used mainly for luxury brands where the generic
        //    placeholder trims would be especially wrong.
        if let makeDefault = makeTrims[makeKey] { return makeDefault }

        return nil
    }

    /// Generic names the old vehicle picker offered for every make and model.
    private static let genericPlaceholderTrims: Set<String> = ["Base", "Standard", "Sport", "Premium", "Limited"]

    /// The trim a saved vehicle shows and searches with. A generic placeholder that
    /// the curated lineup for this make, model and year does not list was never a
    /// trim on that car, so it reads as "Unspecified". Other trims are kept as stored,
    /// and so is any trim for a model without a curated lineup.
    static func displayedTrim(_ trim: String, make: String, model: String, year: Int) -> String {
        guard genericPlaceholderTrims.contains(trim),
              let lineup = trims(make: make, model: model, year: year),
              !lineup.contains(trim) else { return trim }
        return AppStrings.unspecified
    }

    /// Year-scoped trim lineups for high-volume models whose trims changed
    /// noticeably between generations. Checked before the year-agnostic map.
    private static let modelTrimsByYear: [String: [(years: ClosedRange<Int>, trims: [String])]] = [
        "toyota|camry": [
            (2007...2011, ["CE", "LE", "SE", "XLE"]),
            (2012...2014, ["L", "LE", "SE", "XLE"]),
            (2015...2017, ["LE", "SE", "XSE", "XLE"]),
            (2018...2024, ["L", "LE", "SE", "XSE", "XLE", "TRD"]),
            (2025...2031, ["LE", "SE", "XLE", "XSE"]),
        ],
        "toyota|corolla": [
            (2009...2010, ["Base", "S", "LE", "XLE", "XRS"]),
            (2011...2013, ["L", "S", "LE"]),
            (2014...2019, ["L", "LE", "LE Eco", "S", "XLE", "XSE"]),
            (2020...2031, ["L", "LE", "SE", "XLE", "XSE"]),
        ],
        "toyota|rav4": [
            (2006...2012, ["Base", "Sport", "Limited"]),
            (2013...2015, ["LE", "XLE", "Limited"]),
            (2016...2018, ["LE", "XLE", "SE", "Limited"]),
            (2019...2031, ["LE", "XLE", "XLE Premium", "Adventure", "TRD Off-Road", "Limited"]),
        ],
        "toyota|tacoma": [
            (2005...2015, ["Base", "PreRunner", "SR5", "TRD Sport", "TRD Off-Road", "Limited"]),
            (2016...2023, ["SR", "SR5", "TRD Sport", "TRD Off-Road", "Limited", "TRD Pro"]),
            (2024...2031, ["SR", "SR5", "TRD PreRunner", "TRD Sport", "TRD Off-Road", "Limited", "TRD Pro", "Trailhunter"]),
        ],
        "honda|civic": [
            (2006...2011, ["DX", "LX", "EX", "EX-L", "Si"]),
            (2012...2015, ["LX", "EX", "EX-L", "Si"]),
            (2016...2021, ["LX", "Sport", "EX", "EX-L", "Touring", "Si", "Type R"]),
            (2022...2031, ["LX", "Sport", "EX", "Touring", "Si", "Type R"]),
        ],
        "honda|accord": [
            (2008...2012, ["LX", "LX-P", "EX", "EX-L"]),
            (2013...2017, ["LX", "Sport", "EX", "EX-L", "Touring"]),
            (2018...2022, ["LX", "Sport", "EX", "EX-L", "Touring"]),
            (2023...2031, ["LX", "EX", "Sport", "EX-L", "Sport-L", "Touring"]),
        ],
        "honda|cr-v": [
            (2007...2011, ["LX", "EX", "EX-L", "SE"]),
            (2012...2016, ["LX", "EX", "EX-L", "Touring"]),
            (2017...2022, ["LX", "EX", "EX-L", "Touring"]),
            (2023...2031, ["LX", "EX", "EX-L", "Sport", "Sport-L", "Sport Touring"]),
        ],
        "ford|f-150": [
            (2009...2014, ["XL", "STX", "XLT", "FX4", "Lariat", "King Ranch", "Platinum", "Limited", "Raptor"]),
            (2015...2020, ["XL", "STX", "XLT", "Lariat", "King Ranch", "Platinum", "Limited", "Raptor"]),
            (2021...2031, ["XL", "XLT", "Lariat", "King Ranch", "Platinum", "Tremor", "Limited", "Raptor"]),
        ],
        "ford|mustang": [
            (1984...1986, ["L", "LX", "GT", "SVO"]),
            (1987...1993, ["LX", "GT", "Cobra"]),
            (1994...1998, ["Base", "GT", "Cobra", "SVT Cobra"]),
            (1999...2004, ["Base", "GT", "Mach 1", "Cobra", "Bullitt"]),
            (2005...2010, ["V6", "GT", "Bullitt", "Shelby GT500"]),
            (2011...2014, ["V6", "GT", "Boss 302", "Shelby GT500"]),
            (2015...2023, ["EcoBoost", "GT", "Mach 1", "Shelby GT350", "Shelby GT500"]),
            (2024...2031, ["EcoBoost", "GT", "Dark Horse"]),
        ],
        "chevrolet|silverado 1500": [
            (2014...2018, ["WT", "LS", "LT", "LTZ", "High Country"]),
            (2019...2031, ["WT", "Custom", "LT", "RST", "LTZ", "High Country", "ZR2"]),
        ],
        "jeep|wrangler": [
            (2007...2017, ["Sport", "Sport S", "Sahara", "Rubicon"]),
            (2018...2031, ["Sport", "Sport S", "Willys", "Sahara", "Rubicon", "Rubicon 392"]),
        ],
        "nissan|rogue": [
            (2008...2013, ["S", "SV", "SL"]),
            (2014...2020, ["S", "SV", "SL"]),
            (2021...2031, ["S", "SV", "SL", "Platinum"]),
        ],
        "nissan|altima": [
            (2013...2018, ["2.5 S", "2.5 SV", "2.5 SL", "3.5 SR", "3.5 SL"]),
            (2019...2031, ["S", "SV", "SR", "SL", "Platinum"]),
        ],
        "ford|explorer": [
            (2011...2015, ["Base", "XLT", "Limited", "Sport"]),
            (2016...2019, ["Base", "XLT", "Limited", "Sport", "Platinum"]),
            (2020...2020, ["Base", "XLT", "Limited", "ST", "Platinum"]),
            (2021...2031, ["Base", "XLT", "Limited", "ST", "Timberline", "King Ranch", "Platinum"]),
        ],
        "chevrolet|equinox": [
            (2010...2016, ["LS", "LT", "LTZ"]),
            (2017...2017, ["L", "LS", "LT", "Premier"]),
            (2018...2031, ["L", "LS", "LT", "RS", "Premier"]),
        ],
        "jeep|grand cherokee": [
            (2011...2021, ["Laredo", "Limited", "Trailhawk", "Overland", "Summit", "SRT", "Trackhawk"]),
            (2022...2031, ["Laredo", "Limited", "Trailhawk", "Overland", "Summit"]),
        ],
        "toyota|sienna": [
            (2011...2012, ["Base", "LE", "SE", "XLE", "Limited"]),
            (2013...2020, ["L", "LE", "SE", "XLE", "Limited"]),
            (2021...2031, ["LE", "XLE", "XSE", "Limited", "Platinum", "Woodland Edition"]),
        ],
        "toyota|4runner": [
            (2010...2016, ["SR5", "Trail", "Limited", "TRD Pro"]),
            (2017...2021, ["SR5", "TRD Off-Road", "Limited", "TRD Pro"]),
            (2022...2024, ["SR5", "TRD Sport", "TRD Off-Road", "Limited", "TRD Pro"]),
            (2025...2031, ["SR5", "TRD Sport", "TRD Off-Road", "Limited", "Platinum", "TRD Pro", "Trailhunter"]),
        ],
        "toyota|highlander": [
            (2008...2010, ["Base", "Sport", "Limited"]),
            (2011...2013, ["Base", "SE", "Limited"]),
            (2014...2019, ["LE", "LE Plus", "XLE", "SE", "Limited", "Limited Platinum"]),
            (2020...2031, ["L", "LE", "XLE", "XSE", "Limited", "Platinum"]),
        ],
        "toyota|tundra": [
            (2007...2021, ["SR", "SR5", "Limited", "Platinum", "1794 Edition", "TRD Pro"]),
            (2022...2031, ["SR", "SR5", "Limited", "Platinum", "1794 Edition", "TRD Pro", "Capstone"]),
        ],
        "honda|pilot": [
            (2009...2015, ["LX", "EX", "EX-L", "Touring"]),
            (2016...2022, ["LX", "EX", "EX-L", "Touring", "Elite", "Black Edition"]),
            (2023...2031, ["Sport", "EX-L", "TrailSport", "Touring", "Elite", "Black Edition"]),
        ],
        "honda|odyssey": [
            (2011...2017, ["LX", "EX", "EX-L", "Touring", "Touring Elite"]),
            (2018...2031, ["LX", "EX", "EX-L", "Touring", "Elite"]),
        ],
        "subaru|outback": [
            (2010...2014, ["2.5i", "2.5i Premium", "2.5i Limited", "3.6R"]),
            (2015...2019, ["2.5i", "Premium", "Limited", "Touring", "3.6R"]),
            (2020...2031, ["Base", "Premium", "Onyx Edition", "Limited", "Touring", "Wilderness"]),
        ],
        "subaru|forester": [
            (2009...2013, ["2.5X", "2.5X Premium", "2.5X Limited", "2.5XT"]),
            (2014...2018, ["2.5i", "Premium", "Limited", "Touring", "2.0XT"]),
            (2019...2031, ["Base", "Premium", "Sport", "Limited", "Touring", "Wilderness"]),
        ],
        "hyundai|elantra": [
            (2011...2016, ["GLS", "SE", "Limited", "Sport"]),
            (2017...2020, ["SE", "SEL", "Value", "Eco", "Limited", "Sport"]),
            (2021...2031, ["SE", "SEL", "N Line", "Limited", "N"]),
        ],
        "hyundai|sonata": [
            (2011...2014, ["GLS", "SE", "Limited"]),
            (2015...2019, ["SE", "Sport", "Eco", "Limited"]),
            (2020...2031, ["SE", "SEL", "SEL Plus", "Limited", "N Line"]),
        ],
        "kia|sorento": [
            (2011...2015, ["LX", "EX", "SX", "Limited"]),
            (2016...2020, ["L", "LX", "EX", "SX", "SX Limited"]),
            (2021...2031, ["LX", "S", "EX", "SX", "SX Prestige", "X-Line"]),
        ],
        "ford|escape": [
            (2001...2007, ["XLS", "XLT", "Limited", "Hybrid"]),
            (2008...2012, ["XLS", "XLT", "Limited", "Hybrid"]),
            (2013...2016, ["S", "SE", "SEL", "Titanium"]),
            (2017...2017, ["S", "SE", "Titanium"]),
            (2018...2022, ["S", "SE", "SEL", "Titanium"]),
            (2023...2031, ["Active", "ST-Line", "ST-Line Select", "ST-Line Elite", "Platinum"]),
        ],
        "gmc|sierra 1500": [
            (2014...2018, ["Base", "SLE", "SLT", "Denali"]),
            (2019...2031, ["Pro", "SLE", "Elevation", "SLT", "AT4", "Denali", "Denali Ultimate"]),
        ],
        "ram|1500": [
            // Approximate: the sources agree on most names, not on every trim.
            (2011...2012, ["ST", "SLT", "Sport", "Big Horn", "Laramie", "Laramie Longhorn"]),
            (2013...2017, ["Tradesman", "Express", "SLT", "Big Horn", "Sport", "Laramie", "Laramie Longhorn", "Limited"]),
            (2018...2018, ["Tradesman", "Express", "SLT", "Big Horn", "Sport", "Laramie", "Laramie Longhorn", "Limited", "Rebel"]),
            (2019...2031, ["Tradesman", "Big Horn", "Laramie", "Rebel", "Limited Longhorn", "Limited", "TRX"]),
        ],
        "hyundai|tucson": [
            (2010...2015, ["GLS", "SE", "Limited"]),
            (2016...2021, ["SE", "SEL", "Value", "Sport", "Limited", "Ultimate"]),
            (2022...2031, ["SE", "SEL", "N Line", "XRT", "Limited"]),
        ],
        "hyundai|santa fe": [
            (2013...2018, ["GLS", "SE", "Sport", "Limited"]),
            (2019...2023, ["SE", "SEL", "Limited", "Calligraphy", "XRT"]),
            (2024...2031, ["SE", "SEL", "XRT", "Limited", "Calligraphy"]),
        ],
        "kia|sportage": [
            (2011...2016, ["Base", "LX", "EX", "SX"]),
            (2017...2022, ["LX", "EX", "SX", "SX Turbo"]),
            (2023...2031, ["LX", "EX", "X-Line", "SX", "SX Prestige"]),
        ],
        "subaru|crosstrek": [
            (2013...2017, ["2.0i", "2.0i Premium", "2.0i Limited"]),
            (2018...2023, ["Base", "Premium", "Sport", "Limited"]),
            (2024...2031, ["Base", "Premium", "Sport", "Limited", "Wilderness"]),
        ],
        "mazda|cx-5": [
            (2013...2016, ["Sport", "Touring", "Grand Touring"]),
            (2017...2031, ["Sport", "Touring", "Grand Touring", "Grand Touring Reserve", "Carbon Edition", "Signature"]),
        ],
        "toyota|prius": [
            (2010...2015, ["Two", "Three", "Four", "Five"]),
            (2016...2022, ["L Eco", "LE", "XLE", "Limited"]),
            (2023...2031, ["LE", "XLE", "Limited"]),
        ],
        "ford|edge": [
            (2011...2014, ["SE", "SEL", "Limited", "Sport"]),
            (2015...2018, ["SE", "SEL", "Titanium", "Sport"]),
            (2019...2024, ["SE", "SEL", "Titanium", "ST-Line", "ST"]),
        ],
        "chevrolet|malibu": [
            (2008...2012, ["LS", "LT", "LTZ"]),
            (2013...2015, ["LS", "LT", "LTZ", "Eco"]),
            (2016...2024, ["L", "LS", "LT", "RS", "Premier"]),
        ],
        "dodge|charger": [
            (2011...2014, ["SE", "SXT", "R/T", "R/T Road & Track", "SRT8"]),
            (2015...2023, ["SXT", "GT", "R/T", "Scat Pack", "SRT Hellcat"]),
        ],
        "jeep|cherokee": [
            (2014...2018, ["Sport", "Latitude", "Limited", "Trailhawk", "Overland"]),
            (2019...2023, ["Latitude", "Latitude Plus", "Limited", "Trailhawk", "High Altitude"]),
        ],
        "volkswagen|jetta": [
            (2011...2018, ["S", "SE", "SEL", "GLI"]),
            (2019...2031, ["S", "SE", "R-Line", "SEL", "GLI"]),
        ],
        "chevrolet|tahoe": [
            (2007...2014, ["LS", "LT", "LTZ"]),
            (2015...2020, ["LS", "LT", "Z71", "Premier"]),
            (2021...2031, ["LS", "LT", "RST", "Z71", "Premier", "High Country"]),
        ],
        "nissan|pathfinder": [
            (2013...2020, ["S", "SV", "SL", "Platinum"]),
            (2022...2031, ["S", "SV", "SL", "Platinum", "Rock Creek"]),
        ],
        "nissan|maxima": [
            (2009...2014, ["S", "SV", "Sport"]),
            (2016...2031, ["S", "SV", "SL", "SR", "Platinum"]),
        ],
        "honda|hr-v": [
            (2016...2022, ["LX", "Sport", "EX", "EX-L"]),
            (2023...2031, ["LX", "Sport", "EX-L"]),
        ],
        "honda|ridgeline": [
            (2006...2014, ["RT", "RTS", "RTL", "Sport", "Special Edition"]),
            (2017...2022, ["RT", "Sport", "RTL", "RTL-E", "Black Edition"]),
            (2023...2031, ["Sport", "RTL", "TrailSport", "Black Edition"]),
        ],
        "ford|fusion": [
            (2010...2012, ["S", "SE", "SEL", "Sport", "Hybrid"]),
            (2013...2016, ["S", "SE", "Titanium"]),
            (2017...2018, ["S", "SE", "Titanium", "Sport", "Platinum"]),
            (2019...2020, ["S", "SE", "SEL", "Titanium"]),
        ],
        "ford|focus": [
            (2008...2011, ["S", "SE", "SES", "SEL"]),
            (2012...2018, ["S", "SE", "SEL", "Titanium", "ST", "RS"]),
        ],
        "ford|expedition": [
            (2007...2014, ["XL", "XLT", "Eddie Bauer", "Limited", "King Ranch"]),
            (2015...2017, ["XLT", "Limited", "King Ranch", "Platinum"]),
            (2018...2021, ["XL", "XLT", "Limited", "King Ranch", "Platinum"]),
            (2022...2031, ["XL", "STX", "XLT", "Limited", "Timberline", "King Ranch", "Platinum"]),
        ],
        "chevrolet|traverse": [
            (2009...2017, ["LS", "LT", "LTZ"]),
            (2018...2023, ["L", "LS", "LT", "RS", "Premier", "High Country"]),
            (2024...2031, ["LS", "LT", "Z71", "RS", "High Country"]),
        ],
        "chevrolet|colorado": [
            (2015...2022, ["Base", "WT", "LT", "Z71", "ZR2"]),
            (2023...2031, ["WT", "LT", "Trail Boss", "Z71", "ZR2"]),
        ],
        "chevrolet|camaro": [
            (1982...1992, ["Sport Coupe", "Berlinetta", "LT", "RS", "Z28", "IROC-Z"]),
            (1993...2002, ["Base", "RS", "Z28", "SS"]),
            (2010...2015, ["LS", "LT", "SS", "ZL1"]),
            (2016...2024, ["LS", "LT", "SS", "ZL1"]),
        ],
        "gmc|acadia": [
            (2007...2016, ["SL", "SLE", "SLT", "Denali"]),
            (2017...2023, ["SL", "SLE", "SLT", "AT4", "Denali"]),
            (2024...2031, ["Elevation", "AT4", "Denali"]),
        ],
        "gmc|terrain": [
            (2010...2012, ["SLE", "SLT"]),
            (2013...2017, ["SLE", "SLT", "Denali"]),
            (2018...2031, ["SL", "SLE", "SLT", "AT4", "Denali"]),
        ],
        "nissan|murano": [
            (2009...2014, ["S", "SV", "SL", "LE"]),
            (2015...2031, ["S", "SV", "SL", "Platinum"]),
        ],
        "nissan|frontier": [
            (2005...2021, ["S", "SV", "PRO-X", "PRO-4X", "SL"]),
            (2022...2031, ["S", "SV", "PRO-X", "PRO-4X"]),
        ],
        "dodge|challenger": [
            (2008...2014, ["SE", "SXT", "R/T", "SRT8"]),
            (2015...2023, ["SXT", "GT", "R/T", "Scat Pack", "SRT Hellcat"]),
        ],
        "dodge|durango": [
            (2011...2020, ["SXT", "Rallye", "Crew", "R/T", "Citadel", "SRT"]),
            (2021...2031, ["SXT", "GT", "R/T", "Citadel", "SRT 392", "SRT Hellcat"]),
        ],
        "kia|soul": [
            (2010...2013, ["Base", "+", "!"]),
            (2014...2019, ["Base", "+", "!", "Turbo"]),
            (2020...2031, ["LX", "S", "GT-Line", "EX", "X-Line", "Turbo"]),
        ],
        "kia|forte": [
            (2010...2013, ["EX", "SX", "Koup"]),
            (2014...2018, ["LX", "S", "EX", "SX"]),
            (2019...2031, ["FE", "LXS", "GT-Line", "EX", "GT"]),
        ],
        "hyundai|kona": [
            (2018...2023, ["SE", "SEL", "N Line", "Limited", "N"]),
            (2024...2031, ["SE", "SEL", "N Line", "Limited"]),
        ],
        "volkswagen|tiguan": [
            (2009...2017, ["S", "SE", "SEL", "R-Line"]),
            (2018...2031, ["S", "SE", "SE R-Line Black", "SEL R-Line"]),
        ],
        "volkswagen|passat": [
            (2012...2019, ["S", "SE", "SEL", "R-Line"]),
            (2020...2031, ["S", "SE", "R-Line"]),
        ],
        "subaru|legacy": [
            (2010...2014, ["2.5i", "2.5i Premium", "2.5i Limited", "2.5GT", "3.6R"]),
            (2015...2019, ["2.5i", "Premium", "Sport", "Limited", "3.6R"]),
            (2020...2031, ["Base", "Premium", "Sport", "Limited", "Touring XT"]),
        ],
        "toyota|avalon": [
            (2013...2015, ["XLE", "Touring", "Limited"]),
            (2016...2018, ["XLE", "XSE", "Touring", "Limited"]),
            (2019...2031, ["XLE", "XSE", "Touring", "Limited", "TRD"]),
        ],
        "honda|fit": [
            (2009...2013, ["Base", "Sport"]),
            (2015...2020, ["LX", "EX", "EX-L", "Sport"]),
        ],
        "nissan|versa": [
            (2012...2019, ["S", "SV", "SL"]),
            (2020...2031, ["S", "SV", "SR"]),
        ],
        "buick|enclave": [
            (2008...2017, ["CX", "CXL", "Leather", "Premium"]),
            (2018...2031, ["Preferred", "Essence", "Premium", "Avenir"]),
        ],
        "chevrolet|cruze": [
            (2011...2015, ["LS", "LT", "LTZ", "Eco", "Diesel"]),
            (2016...2019, ["L", "LS", "LT", "Premier"]),
        ],
        "toyota|sequoia": [
            (2008...2022, ["SR5", "Limited", "Platinum", "TRD Pro"]),
            (2023...2031, ["SR5", "Limited", "Platinum", "Capstone", "TRD Pro"]),
        ],
        "ford|ranger": [
            (2019...2023, ["XL", "XLT", "Lariat"]),
            (2024...2031, ["XL", "XLT", "Lariat", "Raptor"]),
        ],
        "chevrolet|sonic": [
            // 2015 and 2016 had LTZ and RS. From 2017 the lineup was LS, LT and
            // Premier, and RS became a sedan appearance package. 2019 has no source
            // of its own, so it follows the years either side. US production ended
            // in October 2020, so no 2021 lineup is offered.
            (2015...2016, ["LS", "LT", "LTZ", "RS"]),
            (2017...2020, ["LS", "LT", "Premier"]),
            (2021...2031, []),
        ],
        "chevrolet|trax": [
            // First generation as sold in the US: LTZ at the top through 2016,
            // Premier from 2017, and only LS and LT from 2021. No 2023 model year
            // was sold, so 2023 has no lineup rather than the 2024 one.
            (2015...2016, ["LS", "LT", "LTZ"]),
            (2017...2020, ["LS", "LT", "Premier"]),
            (2021...2022, ["LS", "LT"]),
            (2023...2023, []),
            (2024...2031, ["LS", "1RS", "LT", "2RS", "ACTIV"]),
        ],
        "chevrolet|spark": [
            // 2015 and 2016: LS, 1LT and 2LT. ACTIV was added with the 2017 model
            // year and stayed to the end. 2022 was the last model year sold in the US,
            // so no lineup is offered from 2023.
            (2015...2016, ["LS", "1LT", "2LT"]),
            (2017...2022, ["LS", "1LT", "2LT", "ACTIV"]),
            (2023...2031, []),
        ],
        "chevrolet|impala": [
            // 2015 and 2016: LS, LT and LTZ. From 2017 the LTZ was renamed Premier.
            // The LS was dropped for 2020, which left LT and Premier. Production ended
            // in February 2020, so no 2021 lineup is offered.
            (2015...2016, ["LS", "LT", "LTZ"]),
            (2017...2019, ["LS", "LT", "Premier"]),
            (2020...2020, ["LT", "Premier"]),
            (2021...2031, []),
        ],
        "chevrolet|suburban": [
            (2007...2014, ["LS", "LT", "LTZ"]),
            (2015...2020, ["LS", "LT", "Z71", "Premier"]),
            (2021...2031, ["LS", "LT", "RST", "Z71", "Premier", "High Country"]),
        ],
        "gmc|yukon": [
            (2007...2014, ["SLE", "SLT", "Denali"]),
            (2015...2020, ["SLE", "SLT", "Denali"]),
            (2021...2031, ["SLE", "SLT", "AT4", "Denali", "Denali Ultimate"]),
        ],
        "gmc|canyon": [
            (2015...2022, ["Base", "SL", "Elevation", "AT4", "Denali"]),
            (2023...2031, ["Elevation", "AT4", "Denali", "AT4X"]),
        ],
        "nissan|titan": [
            (2004...2015, ["S", "SV", "PRO-4X", "SL"]),
            (2016...2031, ["S", "SV", "PRO-4X", "Platinum Reserve"]),
        ],
        "nissan|armada": [
            (2005...2015, ["SE", "LE", "SV", "SL", "Platinum"]),
            (2017...2031, ["SV", "SL", "Platinum"]),
        ],
        "ram|2500": [
            (2010...2018, ["Tradesman", "SLT", "Big Horn", "Laramie", "Power Wagon", "Laramie Longhorn", "Limited"]),
            (2019...2031, ["Tradesman", "Big Horn", "Laramie", "Power Wagon", "Limited Longhorn", "Limited"]),
        ],
        "ram|3500": [
            (2010...2018, ["Tradesman", "SLT", "Big Horn", "Laramie", "Laramie Longhorn", "Limited"]),
            (2019...2031, ["Tradesman", "Big Horn", "Laramie", "Limited Longhorn", "Limited"]),
        ],
        "mazda|mazda3": [
            (2010...2013, ["i", "s", "Mazdaspeed3"]),
            (2014...2018, ["i Sport", "i Touring", "s Touring", "s Grand Touring"]),
            (2019...2031, ["2.5 S", "2.5 S Select", "2.5 S Preferred", "2.5 S Premium", "2.5 Turbo"]),
        ],
        // Mazda CX-7 (2007–2012) from published model-year listings. The 2009
        // names are inferred from the 2008 lineup; no source named them.
        "mazda|cx-7": [
            (2007...2009, ["Sport", "Touring", "Grand Touring"]),
            (2010...2010, ["i SV", "i Sport", "s Touring", "s Grand Touring"]),
            (2011...2012, ["i SV", "i Sport", "i Touring", "s Touring", "s Grand Touring"]),
        ],
        "mazda|cx-9": [
            (2007...2015, ["Sport", "Touring", "Grand Touring"]),
            (2016...2031, ["Sport", "Touring", "Grand Touring", "Signature"]),
        ],
        "jeep|compass": [
            (2007...2016, ["Sport", "Latitude", "Limited"]),
            (2017...2031, ["Sport", "Latitude", "Altitude", "Limited", "Trailhawk"]),
        ],
        "volkswagen|atlas": [
            (2018...2023, ["S", "SE", "SE w/Technology", "SEL", "SEL Premium"]),
            (2024...2031, ["SE", "SE w/Technology", "SEL", "SEL Premium R-Line"]),
        ],
        "subaru|wrx": [
            (2015...2021, ["Base", "Premium", "Limited", "STI"]),
            (2022...2031, ["Base", "Premium", "Limited", "GT", "TR"]),
        ],
        "subaru|brz": [
            (2013...2020, ["Premium", "Limited"]),
            (2022...2031, ["Premium", "Limited", "tS"]),
        ],
        "kia|niro": [
            (2017...2022, ["LX", "EX", "EX Premium", "Touring"]),
            (2023...2031, ["LX", "EX", "SX", "SX Touring"]),
        ],
        "lexus|rx": [
            (2010...2015, ["350", "450h", "350 F Sport"]),
            (2016...2022, ["350", "350 F Sport", "350L", "450h", "450hL"]),
            (2023...2031, ["350", "350h", "500h F Sport", "450h+"]),
        ],
        "lexus|es": [
            (2013...2018, ["350", "300h"]),
            (2019...2031, ["250", "350", "350 F Sport", "300h"]),
        ],
        "lexus|nx": [
            (2015...2021, ["200t", "300", "300h", "300 F Sport"]),
            (2022...2031, ["250", "350", "350 F Sport", "350h", "450h+"]),
        ],
        "lexus|gx": [
            (2010...2023, ["460", "460 Premium", "460 Luxury"]),
            (2024...2031, ["Premium", "Overtrail", "Luxury"]),
        ],
        "acura|mdx": [
            (2014...2018, ["Base", "Technology", "Advance"]),
            (2019...2020, ["Base", "Technology", "A-Spec", "Advance"]),
            (2022...2031, ["Base", "Technology", "A-Spec", "Advance", "Type S"]),
        ],
        "acura|tlx": [
            (2015...2017, ["Base", "Technology", "Advance"]),
            (2018...2020, ["Base", "Technology", "A-Spec", "Advance"]),
            (2021...2031, ["Base", "Technology", "A-Spec", "Advance", "Type S"]),
        ],
        "acura|rdx": [
            (2013...2018, ["Base", "Technology", "Advance"]),
            (2019...2031, ["Base", "Technology", "A-Spec", "Advance"]),
        ],
        "bmw|3 series": [
            (2012...2015, ["320i", "328i", "335i", "ActiveHybrid 3"]),
            (2016...2018, ["320i", "330i", "340i"]),
            (2019...2031, ["330i", "330i xDrive", "M340i"]),
        ],
        "bmw|5 series": [
            (2010...2016, ["528i", "535i", "550i", "ActiveHybrid 5"]),
            (2017...2023, ["530i", "540i", "M550i"]),
            (2024...2031, ["530i", "540i", "M550i"]),
        ],
        "bmw|x3": [
            (2011...2017, ["xDrive28i", "xDrive35i"]),
            (2018...2024, ["sDrive30i", "xDrive30i", "M40i"]),
            (2025...2031, ["xDrive30", "M50"]),
        ],
        "bmw|x5": [
            (2014...2018, ["xDrive35i", "xDrive50i", "xDrive35d"]),
            (2019...2031, ["sDrive40i", "xDrive40i", "xDrive50e", "M60i"]),
        ],
        "mercedes-benz|c-class": [
            (2015...2021, ["C 300", "C 300 4MATIC", "AMG C 43", "AMG C 63"]),
            (2022...2031, ["C 300", "C 300 4MATIC", "AMG C 43"]),
        ],
        "audi|a4": [
            (2009...2016, ["Premium", "Premium Plus", "Prestige", "S4"]),
            (2017...2031, ["Premium", "Premium Plus", "Prestige", "S4"]),
        ],
        "audi|q5": [
            (2009...2017, ["Premium", "Premium Plus", "Prestige", "SQ5"]),
            (2018...2031, ["Premium", "Premium Plus", "Prestige", "SQ5"]),
        ],
        "ford|f-250": [
            (2008...2010, ["XL", "XLT", "Lariat", "King Ranch"]),
            (2011...2016, ["XL", "XLT", "Lariat", "King Ranch", "Platinum"]),
            (2017...2031, ["XL", "XLT", "Lariat", "King Ranch", "Platinum", "Limited"]),
        ],
        "ford|f-350": [
            (2008...2010, ["XL", "XLT", "Lariat", "King Ranch"]),
            (2011...2016, ["XL", "XLT", "Lariat", "King Ranch", "Platinum"]),
            (2017...2031, ["XL", "XLT", "Lariat", "King Ranch", "Platinum", "Limited"]),
        ],
        "ford|taurus": [
            (2008...2009, ["SE", "SEL", "Limited"]),
            (2010...2019, ["SE", "SEL", "Limited", "SHO"]),
        ],
        "ford|flex": [
            (2009...2010, ["SE", "SEL", "Limited"]),
            (2011...2012, ["SE", "SEL", "Limited", "Titanium"]),
            (2013...2019, ["SE", "SEL", "Limited"]),
        ],
        "ford|transit connect": [
            (2010...2013, ["XL", "XLT"]),
            (2014...2023, ["XL", "XLT", "Titanium"]),
        ],
    ]

    /// Trim lineups keyed by "make|model" (both lowercased).
    private static let modelTrims: [String: [String]] = [
        // Honda
        "honda|civic": ["LX", "Sport", "EX", "EX-L", "Touring", "Si", "Type R"],
        "honda|accord": ["LX", "Sport", "EX-L", "Sport SE", "Touring", "Hybrid"],
        "honda|cr-v": ["LX", "EX", "EX-L", "Sport", "Sport-L", "Touring", "Sport Touring"],
        "honda|pilot": ["Sport", "EX-L", "TrailSport", "Touring", "Elite", "Black Edition"],
        "honda|odyssey": ["EX", "EX-L", "Sport", "Touring", "Elite"],
        "honda|hr-v": ["LX", "Sport", "EX-L"],

        // Toyota
        "toyota|camry": ["LE", "SE", "XLE", "XSE", "TRD"],
        "toyota|corolla": ["L", "LE", "SE", "XLE", "XSE"],
        "toyota|rav4": ["LE", "XLE", "XLE Premium", "Adventure", "TRD Off-Road", "Limited"],
        "toyota|tacoma": ["SR", "SR5", "TRD Sport", "TRD Off-Road", "Limited", "TRD Pro"],
        "toyota|tundra": ["SR", "SR5", "Limited", "Platinum", "1794 Edition", "TRD Pro"],
        "toyota|highlander": ["L", "LE", "XLE", "XSE", "Limited", "Platinum"],
        "toyota|4runner": ["SR5", "TRD Sport", "TRD Off-Road", "Limited", "TRD Pro"],
        "toyota|prius": ["LE", "XLE", "Limited"],

        // Ford
        "ford|f-150": ["XL", "XLT", "Lariat", "King Ranch", "Platinum", "Limited", "Raptor"],
        "ford|mustang": ["EcoBoost", "EcoBoost Premium", "GT", "GT Premium", "Mach 1", "Dark Horse"],
        "ford|explorer": ["Base", "XLT", "Limited", "ST", "Platinum", "King Ranch"],
        "ford|escape": ["Active", "ST-Line", "ST-Line Select", "ST-Line Elite", "Platinum"],
        "ford|edge": ["SE", "SEL", "ST-Line", "Titanium", "ST"],
        "ford|bronco": ["Base", "Big Bend", "Black Diamond", "Outer Banks", "Badlands", "Wildtrak", "Raptor"],

        // Chevrolet
        "chevrolet|silverado 1500": ["WT", "Custom", "LT", "RST", "LTZ", "High Country", "ZR2"],
        "chevrolet|equinox": ["LS", "LT", "RS", "Premier"],
        "chevrolet|malibu": ["LS", "RS", "LT", "Premier"],
        "chevrolet|tahoe": ["LS", "LT", "RST", "Z71", "Premier", "High Country"],
        "chevrolet|traverse": ["LS", "LT", "RS", "Z71", "High Country"],
        "chevrolet|colorado": ["WT", "LT", "Trail Boss", "Z71", "ZR2"],

        // GMC
        "gmc|sierra 1500": ["Pro", "SLE", "Elevation", "SLT", "AT4", "Denali", "Denali Ultimate"],

        // Ram
        "ram|1500": ["Tradesman", "Big Horn", "Laramie", "Rebel", "Limited Longhorn", "Limited", "TRX"],

        // Jeep
        "jeep|wrangler": ["Sport", "Sport S", "Willys", "Sahara", "Rubicon", "Rubicon 392"],
        "jeep|grand cherokee": ["Laredo", "Limited", "Trailhawk", "Overland", "Summit"],
        "jeep|cherokee": ["Latitude", "Latitude Lux", "Altitude", "Trailhawk", "Limited"],
        "jeep|compass": ["Sport", "Latitude", "Altitude", "Limited", "Trailhawk"],

        // Nissan
        "nissan|altima": ["S", "SV", "SR", "SL", "Platinum"],
        "nissan|rogue": ["S", "SV", "SL", "Platinum"],
        "nissan|sentra": ["S", "SV", "SR"],
        "nissan|frontier": ["S", "SV", "PRO-X", "PRO-4X"],

        // Subaru
        "subaru|outback": ["Base", "Premium", "Onyx Edition", "Limited", "Touring", "Wilderness"],
        "subaru|forester": ["Base", "Premium", "Sport", "Limited", "Touring", "Wilderness"],
        "subaru|crosstrek": ["Base", "Premium", "Sport", "Limited", "Wilderness"],
        "subaru|impreza": ["Base", "Sport", "RS"],

        // Hyundai
        "hyundai|elantra": ["SE", "SEL", "N Line", "Limited", "N"],
        "hyundai|sonata": ["SE", "SEL", "SEL Plus", "Limited", "N Line"],
        "hyundai|tucson": ["SE", "SEL", "XRT", "Limited"],
        "hyundai|santa fe": ["SE", "SEL", "XRT", "Limited", "Calligraphy"],

        // Kia
        "kia|sorento": ["LX", "S", "EX", "SX", "SX Prestige", "X-Line"],
        "kia|telluride": ["LX", "S", "EX", "SX", "SX Prestige", "X-Pro"],
        "kia|sportage": ["LX", "EX", "X-Line", "SX", "SX Prestige"],
        "kia|forte": ["LX", "LXS", "GT-Line", "GT"],

        // Volkswagen
        "volkswagen|jetta": ["S", "Sport", "SE", "SEL", "GLI"],
        "volkswagen|tiguan": ["S", "SE", "SE R-Line Black", "SEL R-Line"],

        // Mazda
        "mazda|cx-5": ["S", "S Select", "S Preferred", "S Carbon Edition", "S Premium", "S Premium Plus"],
        "mazda|cx-50": ["S Select", "S Preferred", "S Premium", "S Premium Plus", "Turbo Premium Plus"],
        "mazda|mazda3": ["2.5 S", "2.5 S Select", "2.5 S Preferred", "2.5 S Carbon Edition", "2.5 S Premium", "2.5 Turbo Premium Plus"],
        "mazda|cx-30": ["2.5 S", "2.5 S Select", "2.5 S Preferred", "2.5 S Premium", "2.5 Turbo Premium Plus"],
        "mazda|cx-9": ["Touring", "Carbon Edition", "Grand Touring", "Signature"],
        "mazda|cx-90": ["Select", "Preferred", "Premium", "Premium Plus", "Turbo S"],
        "mazda|mazda6": ["Sport", "Touring", "Grand Touring", "Grand Touring Reserve", "Signature"],
        "mazda|mx-5 miata": ["Sport", "Club", "Grand Touring"],

        // Honda (additional)
        "honda|passport": ["Sport", "EX-L", "TrailSport", "Elite", "Black Edition"],
        "honda|ridgeline": ["Sport", "RTL", "TrailSport", "Black Edition"],
        "honda|fit": ["LX", "Sport", "EX", "EX-L"],
        "honda|insight": ["LX", "EX", "Touring"],

        // Toyota (additional)
        "toyota|sienna": ["LE", "XLE", "XSE", "Limited", "Platinum", "Woodland Edition"],
        "toyota|venza": ["LE", "XLE", "Limited"],
        "toyota|avalon": ["XLE", "XSE", "Limited", "Touring", "TRD"],
        "toyota|corolla cross": ["L", "LE", "XLE"],
        "toyota|sequoia": ["SR5", "Limited", "Platinum", "TRD Pro", "Capstone"],
        "toyota|gr86": ["Base", "Premium"],
        "toyota|supra": ["2.0", "3.0", "3.0 Premium", "A91 Edition"],
        "toyota|c-hr": ["LE", "XLE", "Limited"],
        "toyota|land cruiser": ["1958", "Land Cruiser", "First Edition"],

        // Ford (additional)
        "ford|f-250": ["XL", "XLT", "Lariat", "King Ranch", "Platinum", "Limited"],
        "ford|f-350": ["XL", "XLT", "Lariat", "King Ranch", "Platinum", "Limited"],
        "ford|f-450": ["XL", "XLT", "Lariat", "King Ranch", "Platinum", "Limited"],
        "ford|ecosport": ["S", "SE", "SES", "Titanium"],
        "ford|transit": ["Base", "XL", "XLT"],
        "ford|e-350": ["XL", "XLT"],
        "ford|excursion": ["XLS", "XLT", "Eddie Bauer", "Limited"],
        "ford|crown victoria": ["Base", "LX", "LX Sport", "Police Interceptor"],
        "ford|five hundred": ["SE", "SEL", "Limited"],
        "ford|freestyle": ["SE", "SEL", "Limited"],
        "ford|freestar": ["S", "SE", "SEL", "Limited"],
        "ford|c-max": ["SE", "SEL", "Titanium", "Energi"],
        "ford|thunderbird": ["Deluxe", "Premium"],
        "ford|ranger": ["XL", "XLT", "Lariat", "Raptor"],
        "ford|expedition": ["XL", "XLT", "Limited", "Timberline", "King Ranch", "Platinum"],
        "ford|bronco sport": ["Base", "Big Bend", "Outer Banks", "Heritage", "Badlands"],
        "ford|maverick": ["XL", "XLT", "Lariat", "Tremor"],
        "ford|fusion": ["S", "SE", "SEL", "Titanium"],
        "ford|focus": ["S", "SE", "SEL", "Titanium", "ST", "RS"],

        // Chevrolet (additional)
        "chevrolet|silverado 2500hd": ["WT", "Custom", "LT", "LTZ", "High Country"],
        "chevrolet|suburban": ["LS", "LT", "RST", "Z71", "Premier", "High Country"],
        "chevrolet|blazer": ["2LT", "3LT", "RS", "Premier"],
        "chevrolet|trailblazer": ["LS", "LT", "ACTIV", "RS"],
        "chevrolet|trax": ["LS", "1RS", "LT", "2RS", "ACTIV"],
        "chevrolet|camaro": ["LS", "LT", "SS", "ZL1"],
        "chevrolet|corvette": ["Stingray", "Z06", "E-Ray", "ZR1"],
        "chevrolet|impala": ["LS", "LT", "Premier"],
        "chevrolet|cruze": ["L", "LS", "LT", "Premier"],
        "chevrolet|spark": ["LS", "1LT", "2LT", "ACTIV"],

        // GMC (additional)
        "gmc|sierra 2500hd": ["Pro", "SLE", "SLT", "AT4", "Denali"],
        "gmc|yukon": ["SLE", "SLT", "AT4", "Denali", "Denali Ultimate"],
        "gmc|acadia": ["Elevation", "AT4", "Denali"],
        "gmc|terrain": ["SLE", "SLT", "AT4", "Denali"],
        "gmc|canyon": ["Elevation", "AT4", "Denali", "AT4X"],

        // Ram (additional)
        "ram|2500": ["Tradesman", "Big Horn", "Laramie", "Power Wagon", "Limited Longhorn", "Limited"],
        "ram|3500": ["Tradesman", "Big Horn", "Laramie", "Limited Longhorn", "Limited"],

        // Jeep (additional)
        "jeep|gladiator": ["Sport", "Sport S", "Willys", "Mojave", "Rubicon"],
        "jeep|renegade": ["Sport", "Latitude", "Altitude", "Limited", "Trailhawk"],
        "jeep|wagoneer": ["Series I", "Series II", "Series III"],
        "jeep|grand wagoneer": ["Series I", "Series II", "Series III", "Obsidian"],

        // Nissan (additional)
        "nissan|murano": ["S", "SV", "SL", "Platinum"],
        "nissan|pathfinder": ["S", "SV", "SL", "Platinum", "Rock Creek"],
        "nissan|kicks": ["S", "SV", "SR"],
        "nissan|maxima": ["SV", "SR", "Platinum"],
        "nissan|titan": ["S", "SV", "PRO-4X", "Platinum Reserve"],
        "nissan|versa": ["S", "SV", "SR"],
        "nissan|armada": ["SV", "SL", "Platinum"],

        // Subaru (additional)
        "subaru|ascent": ["Base", "Premium", "Onyx Edition", "Limited", "Touring"],
        "subaru|legacy": ["Base", "Premium", "Sport", "Limited", "Touring"],
        "subaru|wrx": ["Base", "Premium", "Limited", "GT", "TR"],
        "subaru|brz": ["Premium", "Limited", "tS"],

        // Hyundai (additional)
        "hyundai|kona": ["SE", "SEL", "N Line", "Limited", "N"],
        "hyundai|palisade": ["SE", "SEL", "XRT", "Limited", "Calligraphy"],
        "hyundai|venue": ["SE", "SEL", "Limited"],
        "hyundai|accent": ["SE", "SEL", "Limited"],
        "hyundai|santa cruz": ["SE", "SEL", "XRT", "Limited"],
        "hyundai|ioniq": ["Blue", "SE", "SEL", "Limited"],

        // Kia (additional)
        "kia|soul": ["LX", "S", "GT-Line", "EX", "X-Line", "Turbo"],
        "kia|seltos": ["LX", "S", "EX", "SX", "X-Line"],
        "kia|carnival": ["LX", "EX", "SX", "SX Prestige"],
        "kia|optima": ["LX", "S", "EX", "SX"],
        "kia|rio": ["LX", "S"],
        "kia|niro": ["LX", "EX", "EX Premium", "SX Touring"],
        "kia|k5": ["LXS", "GT-Line", "EX", "GT"],

        // Volkswagen (additional)
        "volkswagen|atlas": ["SE", "SE w/Technology", "SEL", "SEL Premium R-Line"],
        "volkswagen|passat": ["S", "SE", "R-Line", "SEL"],
        "volkswagen|golf": ["S", "SE", "GTI", "R"],
        "volkswagen|gti": ["S", "SE", "Autobahn"],
        "volkswagen|taos": ["S", "SE", "SEL"],
        "volkswagen|arteon": ["SE", "SEL R-Line", "SEL Premium R-Line"],

        // Dodge
        "dodge|charger": ["SXT", "GT", "R/T", "Scat Pack", "SRT Hellcat"],
        "dodge|challenger": ["SXT", "GT", "R/T", "Scat Pack", "SRT Hellcat"],
        "dodge|durango": ["SXT", "GT", "R/T", "Citadel", "SRT 392", "SRT Hellcat"],
        "dodge|hornet": ["GT", "GT Plus", "R/T", "R/T Plus"],

        // Chrysler
        "chrysler|pacifica": ["Touring", "Touring L", "Limited", "Pinnacle"],
        "chrysler|300": ["Touring", "300S", "300C"],

        // Buick
        "buick|encore": ["Preferred", "Sport Touring"],
        "buick|encore gx": ["Preferred", "Sport Touring", "Avenir"],
        "buick|enclave": ["Preferred", "Essence", "Premium", "Avenir"],
        "buick|envision": ["Preferred", "Essence", "Avenir"],

        // Lexus
        "lexus|rx": ["350", "350 F Sport", "350h", "450h+", "500h F Sport"],
        "lexus|nx": ["250", "350", "350 F Sport", "350h", "450h+"],
        "lexus|es": ["250", "350", "350 F Sport", "300h"],
        "lexus|gx": ["Premium", "Overtrail", "Luxury"],
        "lexus|is": ["300", "350 F Sport", "500 F Sport"],
        "lexus|ux": ["250h", "250h F Sport"],

        // Acura
        "acura|mdx": ["Base", "Technology", "A-Spec", "Advance", "Type S"],
        "acura|rdx": ["Base", "Technology", "A-Spec", "Advance"],
        "acura|tlx": ["Base", "Technology", "A-Spec", "Advance", "Type S"],
        "acura|integra": ["Base", "A-Spec", "A-Spec Technology", "Type S"],

        // BMW
        "bmw|3 series": ["330i", "330i xDrive", "M340i", "M340i xDrive"],
        "bmw|5 series": ["530i", "530i xDrive", "540i", "M550i xDrive"],
        "bmw|x1": ["xDrive28i"],
        "bmw|x3": ["sDrive30i", "xDrive30i", "M40i"],
        "bmw|x5": ["sDrive40i", "xDrive40i", "xDrive50e", "M60i"],
        "bmw|x7": ["xDrive40i", "M60i"],

        // Mercedes-Benz
        "mercedes-benz|c-class": ["C 300", "C 300 4MATIC", "AMG C 43", "AMG C 63 S"],
        "mercedes-benz|e-class": ["E 350", "E 350 4MATIC", "E 450 4MATIC", "AMG E 53"],
        "mercedes-benz|gle": ["GLE 350", "GLE 450", "GLE 580", "AMG GLE 53"],
        "mercedes-benz|glc": ["GLC 300", "GLC 300 4MATIC", "AMG GLC 43"],
        "mercedes-benz|gla": ["GLA 250", "AMG GLA 35"],

        // Audi
        "audi|a3": ["Premium", "Premium Plus", "Prestige"],
        "audi|a4": ["Premium", "Premium Plus", "Prestige", "S line"],
        "audi|a6": ["Premium", "Premium Plus", "Prestige"],
        "audi|q3": ["Premium", "Premium Plus"],
        "audi|q5": ["Premium", "Premium Plus", "Prestige", "SQ5"],
        "audi|q7": ["Premium", "Premium Plus", "Prestige"],

        // Volvo
        "volvo|xc90": ["Core", "Plus", "Ultimate"],
        "volvo|xc60": ["Core", "Plus", "Ultimate"],
        "volvo|xc40": ["Core", "Plus", "Ultimate"],
        "volvo|s60": ["Core", "Plus", "Ultimate"],

        // Tesla
        "tesla|model 3": ["Standard Range", "Long Range", "Performance"],
        "tesla|model y": ["Long Range", "Performance"],
        "tesla|model s": ["Long Range", "Plaid"],
        "tesla|model x": ["Long Range", "Plaid"],

        // Cadillac
        "cadillac|escalade": ["Luxury", "Premium Luxury", "Sport", "Premium Luxury Platinum", "Sport Platinum", "V-Series"],
        "cadillac|xt5": ["Luxury", "Premium Luxury", "Sport"],
        "cadillac|xt4": ["Luxury", "Premium Luxury", "Sport"],
        "cadillac|ct5": ["Luxury", "Premium Luxury", "Sport", "V-Series", "V-Series Blackwing"],

        // Infiniti
        "infiniti|qx60": ["Pure", "Luxe", "Sensory", "Autograph"],
        "infiniti|qx50": ["Pure", "Luxe", "Sensory", "Autograph"],
        "infiniti|q50": ["Pure", "Luxe", "Sensory", "Red Sport 400"],

        // Lincoln
        "lincoln|navigator": ["Reserve", "Black Label"],
        "lincoln|aviator": ["Premiere", "Reserve", "Black Label"],
        "lincoln|corsair": ["Premiere", "Reserve", "Grand Touring"],
        "lincoln|nautilus": ["Premiere", "Reserve", "Black Label"],

        // Mitsubishi
        "mitsubishi|outlander": ["ES", "SE", "SEL", "Platinum"],
        "mitsubishi|outlander sport": ["ES", "SE", "SEL"],
        "mitsubishi|eclipse cross": ["ES", "LE", "SE", "SEL"],
        "mitsubishi|mirage": ["ES", "LE", "SE", "GT"],

        // Ford / Lincoln (additional)
        "ford|taurus": ["SE", "SEL", "Limited", "SHO"],
        "ford|flex": ["SE", "SEL", "Limited"],
        "ford|fiesta": ["S", "SE", "SES", "Titanium", "ST"],
        "ford|transit connect": ["XL", "XLT", "Titanium"],
        "lincoln|mkz": ["Base", "Select", "Reserve"],
        "lincoln|mkx": ["Premiere", "Select", "Reserve"],
        "lincoln|mkc": ["Premiere", "Select", "Reserve", "Black Label"],
        "lincoln|continental": ["Premiere", "Select", "Reserve", "Black Label"],

        // GM (additional)
        "chevrolet|sonic": ["LS", "LT", "LTZ", "RS"],
        "chevrolet|hhr": ["LS", "LT", "SS"],
        "gmc|savana": ["Work Van", "LS", "LT"],
        "buick|lacrosse": ["Base", "Preferred", "Essence", "Premium", "Avenir"],
        "buick|regal": ["Base", "Preferred", "Essence", "GS", "Avenir"],
        "buick|verano": ["Base", "Convenience", "Leather", "Premium"],
        "pontiac|g6": ["Base", "GT", "GTP", "GXP"],
        "pontiac|grand prix": ["Base", "GT", "GXP"],
        "pontiac|vibe": ["Base", "GT"],
        "saturn|vue": ["Base", "XE", "XR", "Red Line"],
        "saturn|aura": ["XE", "XR", "Green Line"],

        // Classic / older models (~1984-2002)
        "pontiac|firebird": ["Base", "Esprit", "Formula", "Trans Am", "Trans Am GTA"],
        "pontiac|grand am": ["SE", "SE1", "SE2", "GT", "GT1"],
        "pontiac|bonneville": ["SE", "SLE", "SSE", "SSEi"],
        "pontiac|sunfire": ["SE", "GT"],
        "pontiac|sunbird": ["LE", "SE", "GT"],
        "pontiac|fiero": ["Base", "SE", "Sport", "GT", "Formula"],
        "pontiac|6000": ["LE", "SE", "STE"],
        "pontiac|trans sport": ["SE", "Montana"],
        "pontiac|montana": ["Base", "Montana", "Vision"],
        "pontiac|aztek": ["Base", "GT", "Rally"],
        "saturn|s-series": ["SL", "SL1", "SL2", "SC1", "SC2", "SW1", "SW2"],
        "saturn|l-series": ["LS", "LS1", "LS2", "LW1", "LW2", "L100", "L200", "L300"],
        "nissan|240sx": ["Base", "XE", "SE", "LE"],
        "nissan|300zx": ["Base", "Turbo", "2+2"],
        "nissan|stanza": ["E", "XE", "GXE", "SE"],
        "nissan|200sx": ["Base", "SE", "SE-R"],
        "nissan|pulsar": ["XE", "SE", "NX"],
        "nissan|pickup": ["Base", "XE", "SE", "King Cab"],
        "ford|escort": ["Pony", "LX", "SE", "GT", "ZX2"],
        "ford|tempo": ["L", "GL", "GLS", "LX"],
        "ford|probe": ["GL", "LX", "GT", "SE"],
        "ford|contour": ["GL", "LX", "SE", "SVT"],
        "ford|windstar": ["GL", "LX", "SE", "SEL", "Limited"],
        "ford|aerostar": ["XL", "XLT", "Eddie Bauer"],
        "chevrolet|cavalier": ["Base", "RS", "VL", "LS", "Z24", "LS Sport"],
        "chevrolet|monte carlo": ["LS", "LT", "SS", "Z34"],
        "chevrolet|lumina": ["Base", "Euro", "LS", "LTZ", "Z34"],
        "chevrolet|s-10": ["Base", "LS", "LT", "ZR2", "SS", "Xtreme"],
        "chevrolet|caprice": ["Classic", "LS", "Impala SS"],
        "chevrolet|beretta": ["Base", "GT", "GTZ", "Z26"],
        "chevrolet|corsica": ["LT", "LTZ"],
        "chevrolet|astro": ["Base", "LS", "LT"],
        "chevrolet|prizm": ["Base", "LSi"],

        // Stellantis (additional)
        "dodge|grand caravan": ["SE", "SXT", "GT", "R/T"],
        "dodge|journey": ["SE", "SXT", "Crossroad", "GT", "R/T"],
        "dodge|dart": ["SE", "SXT", "Aero", "GT", "Limited", "R/T"],
        "dodge|avenger": ["SE", "SXT", "R/T"],
        "chrysler|town & country": ["LX", "Touring", "S", "Limited"],
        "chrysler|200": ["LX", "Touring", "Limited", "S", "C"],
        "jeep|liberty": ["Sport", "Limited", "Renegade"],
        "jeep|patriot": ["Sport", "Latitude", "High Altitude", "Limited"],
        "jeep|commander": ["Sport", "Limited", "Overland"],

        // Nissan / Honda (additional)
        "nissan|juke": ["S", "SV", "SL", "NISMO"],
        "nissan|xterra": ["X", "S", "SV", "PRO-4X"],
        "nissan|quest": ["S", "SV", "SL", "Platinum"],
        "honda|element": ["LX", "EX", "SC"],
        "honda|crosstour": ["EX", "EX-L"],

        // Genesis
        "genesis|g70": ["2.0T", "2.5T", "3.3T"],
        "genesis|g80": ["2.5T", "3.5T"],
        "genesis|g90": ["3.3T", "3.5T", "5.0 Ultimate"],
        "genesis|gv70": ["2.5T", "3.5T"],
        "genesis|gv80": ["2.5T", "3.5T"],

        // Acura / Infiniti (additional)
        "acura|tsx": ["Base", "Technology", "V6", "Special Edition"],
        "acura|tl": ["Base", "Technology", "SH-AWD", "Advance"],
        "acura|ilx": ["Base", "Premium", "Technology", "A-Spec"],
        "infiniti|g37": ["Journey", "x", "Sport", "IPL"],
        "infiniti|q60": ["Pure", "Luxe", "Sport", "Red Sport 400"],
        "infiniti|qx80": ["Luxe", "Premium Select", "Sensory", "Autograph"],

        // Lexus (additional)
        "lexus|ls": ["460", "500", "500h", "500 F Sport"],
        "lexus|gs": ["350", "350 F Sport", "450h", "F"],
        "lexus|rc": ["300", "350", "350 F Sport", "F"],
        "lexus|lx": ["570", "600", "600 F Sport"],

        // BMW / Mercedes / Audi (additional)
        "bmw|2 series": ["230i", "M240i"],
        "bmw|4 series": ["430i", "440i", "M440i"],
        "bmw|7 series": ["740i", "750i", "760i", "M760i"],
        "bmw|x4": ["xDrive30i", "M40i"],
        "bmw|x6": ["sDrive40i", "xDrive40i", "M60i"],
        "mercedes-benz|s-class": ["S 500", "S 580", "Maybach S 580", "AMG S 63"],
        "mercedes-benz|a-class": ["A 220", "AMG A 35"],
        "mercedes-benz|cla": ["CLA 250", "AMG CLA 35", "AMG CLA 45"],
        "mercedes-benz|glb": ["GLB 250", "AMG GLB 35"],
        "audi|a5": ["Premium", "Premium Plus", "Prestige", "S5"],
        "audi|a7": ["Premium Plus", "Prestige", "S7", "RS 7"],
        "audi|q8": ["Premium", "Premium Plus", "Prestige", "SQ8"],

        // Porsche / Land Rover / Mini / Volvo (additional)
        "porsche|cayenne": ["Base", "S", "GTS", "Turbo"],
        "porsche|macan": ["Base", "T", "S", "GTS"],
        "porsche|911": ["Carrera", "Carrera S", "Carrera 4S", "Turbo", "Turbo S", "GT3"],
        "porsche|panamera": ["Base", "4", "4S", "GTS", "Turbo"],
        "land rover|range rover": ["SE", "HSE", "Autobiography", "SV"],
        "land rover|discovery": ["S", "SE", "R-Dynamic S", "R-Dynamic SE"],
        "land rover|defender": ["S", "SE", "X-Dynamic SE", "X"],
        "mini|cooper": ["Base", "S", "John Cooper Works"],
        "mini|countryman": ["Base", "S", "John Cooper Works"],
        "volvo|s90": ["Core", "Plus", "Ultimate"],
        "volvo|v60": ["Core", "Plus", "Ultimate", "Cross Country"],

        // Scion / Mercury (additional, common used vehicles)
        "scion|tc": ["Base", "Release Series", "Monogram"],
        "scion|xb": ["Base", "Release Series"],
        "scion|frs": ["Base", "Release Series"],
        "mercury|grand marquis": ["GS", "LS"],
        "mercury|milan": ["Base", "Premier"],
        "mazda|cx-3": ["Sport", "Touring", "Grand Touring"],
    ]

    /// Brand-flavored defaults for makes where the generic placeholder list would
    /// be particularly misleading. Used only when no model-specific match is found.
    private static let makeTrims: [String: [String]] = [
        "bmw": ["Base", "Premium", "M Sport", "M"],
        "mercedes-benz": ["Base", "Premium", "AMG Line", "AMG"],
        "audi": ["Premium", "Premium Plus", "Prestige", "S Line"],
        "lexus": ["Base", "Premium", "Luxury", "F Sport"],
        "acura": ["Base", "Technology", "A-Spec", "Advance", "Type S"],
        "infiniti": ["Pure", "Luxe", "Sensory", "Autograph"],
        "cadillac": ["Luxury", "Premium Luxury", "Sport", "Platinum"],
        "volvo": ["Core", "Plus", "Ultimate"],
        "tesla": ["Standard Range", "Long Range", "Performance"],
    ]
}
