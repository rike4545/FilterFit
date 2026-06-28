import Foundation

/// Curated, realistic trim levels for popular makes and models so the vehicle
/// picker offers trims that actually exist on the car — instead of a generic
/// "Base / Standard / Sport / Premium / Limited" placeholder that matches almost
/// nothing. Trims are approximate modern (~2015+) lineups; older years vary, so
/// the picker still asks the user to confirm.
enum TrimCatalog {

    /// Realistic trims for a make/model, or `nil` when we have no curated data
    /// (the caller then falls back to a generic list).
    static func trims(make: String, model: String) -> [String]? {
        let makeKey = make.lowercased().trimmingCharacters(in: .whitespaces)
        let modelKey = model.lowercased().trimmingCharacters(in: .whitespaces)

        // 1. Exact "make|model" match.
        if let exact = modelTrims["\(makeKey)|\(modelKey)"] { return exact }

        // 2. Base-model prefix match, so a submodel like "Civic Si" or
        //    "Mustang Mach-E" resolves to its base model's trim set.
        for (key, value) in modelTrims {
            let parts = key.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2, parts[0] == makeKey else { continue }
            if modelKey.hasPrefix(parts[1] + " ") { return value }
        }

        // 3. Make-level default — used mainly for luxury brands where the generic
        //    placeholder trims would be especially wrong.
        if let makeDefault = makeTrims[makeKey] { return makeDefault }

        return nil
    }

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
        "ford|escape": ["Base", "Active", "ST-Line", "ST-Line Select", "Platinum"],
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
