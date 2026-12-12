import Foundation

// MARK: - ACCAirFilterCrossReference
//
// Engine air filter cross-reference captured from the ACC Barcodes shop tool
// (barcodes.alwaysunpredictable.com/crossref, air tab), retrieved
// 2026-09-30. Generated, not hand-written: every number is transcribed
// verbatim.
//
// Engine air filters only — every row in the source is a FRAM CA panel with a
// Purolator A number. There is no cabin air data in it.
//
// The `application` strings are the catalogue's own prose, and they are stored
// as found rather than parsed into make/model/year keys. They have to be: 170
// of them name several vehicles at once ("HONDA ACCORD '17-'13 2.4L, ACURA TLX
// 2.4 '19-15"), the year ranges run backwards, and some are free text
// ("CHEVROLET VARIOUS V8 P/U, VANS, SUV '99-'68 (GMC)"). Guessing a vehicle key
// out of that and then answering fitment with it is how the table this
// replaces came to be wrong, so this one answers part-number lookups and shows
// the application text for a human to read.
//
// So: use it to cross-reference a number in hand (the scanner, the
// cross-reference screen). It is deliberately not wired into automatic
// make/model fitment.

/// One engine air filter application and the numbers that fit it.
struct ACCAirFilterEntry: Identifiable, Hashable {
    /// The catalogue's own description of what this filter fits, verbatim.
    let application: String
    /// FRAM part number (a CA panel), or empty when the source lists none.
    let framPartNumber: String
    /// Lowercased brand key -> part number.
    let crossReferences: [String: String]

    /// Unique per row: one FRAM number can sit on more than one application
    /// (CA11251, CA5056), and a shared id makes SwiftUI drop one of those rows.
    var id: String { "\(framPartNumber)|\(application)" }

    /// Every number on this row, FRAM first.
    var allPartNumbers: [String] {
        ([framPartNumber] + crossReferences.values.sorted()).filter { !$0.isEmpty }
    }
}

enum ACCAirFilterCrossReference {

    /// Rows carrying a part number that matches the query, the same way
    /// CrossReferenceCatalog.lookup matches, so a partial entry still finds a
    /// row. Matching is on part numbers only — not the application text, which
    /// would turn a search for "A35592" into a search for the word Subaru.
    static func matches(_ query: String) -> [ACCAirFilterEntry] {
        let q = CrossReferenceCatalog.normalize(query)
        guard q.count >= 3 else { return [] }
        return entries.filter { entry in
            entry.allPartNumbers.contains { number in
                let p = CrossReferenceCatalog.normalize(number)
                return p == q || p.contains(q) || q.contains(p)
            }
        }
    }

    /// The number a brand publishes for the row an exact part number sits on,
    /// for showing "what else fits this" beside a scanned filter. Brand names
    /// match fuzzily the way the rest of the app does.
    static func siblingParts(forPartNumber number: String, excludingBrand brand: String) -> [(brand: String, partNumber: String)] {
        let q = CrossReferenceCatalog.normalize(number)
        guard q.count >= 3,
              let row = entries.first(where: {
                  $0.allPartNumbers.contains { CrossReferenceCatalog.normalize($0) == q }
              })
        else { return [] }
        let brandKey = brand.lowercased()
        var out: [(brand: String, partNumber: String)] = []
        if !row.framPartNumber.isEmpty, !brandKey.contains("fram") {
            out.append((brand: "FRAM", partNumber: row.framPartNumber))
        }
        out += row.crossReferences
            .filter { !brandKey.contains($0.key) }
            .map { (brand: displayName(forKey: $0.key), partNumber: $0.value) }
        return out.sorted { $0.brand.localizedCaseInsensitiveCompare($1.brand) == .orderedAscending }
    }

    static func displayName(forKey key: String) -> String {
        switch key {
        case "champ":         return "Champ"
        case "performax":     return "Performax"
        case "purolator":     return "Purolator"
        case "super tech":    return "Super Tech"
        case "wix":           return "WIX"
        default:          return key.capitalized
        }
    }

    // MARK: - Table

    static let entries: [ACCAirFilterEntry] = [
        ACCAirFilterEntry(
            application: "NISSAN ALTIMA 2.5L '18-'13",
            framPartNumber: "CA11450",
            crossReferences: ["champ": "AF5220", "purolator": "A46297", "wix": "49073"]
        ),
        ACCAirFilterEntry(
            application: "ACURA RDX '13-'18",
            framPartNumber: "CA11413",
            crossReferences: ["champ": "AF5218", "purolator": "A36276", "wix": "49211"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD '17-'13 2.4L, ACURA TLX 2.4 '19-15",
            framPartNumber: "CA11476",
            crossReferences: ["champ": "AF5222", "performax": "PA-600", "purolator": "A26282", "wix": "49750"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD '17-'13 3.5L, ACURA TLX 3.5L '19-15",
            framPartNumber: "CA11477",
            crossReferences: ["champ": "AF5223", "performax": "PA-601", "purolator": "A26283", "wix": "49760"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SANTA FE SPORT '19-'13",
            framPartNumber: "CA11500",
            crossReferences: ["champ": "AF5224", "purolator": "A36320", "wix": "49670"]
        ),
        ACCAirFilterEntry(
            application: "PRIUS, PRIUS C '19-'12",
            framPartNumber: "CA11426",
            crossReferences: ["champ": "AF5216", "wix": "WA10000"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET MALIBU, IMPALA '19-'13 2.5L",
            framPartNumber: "CA11251",
            crossReferences: ["champ": "AF3174", "performax": "PA-603", "purolator": "A46279", "wix": "WA10254"]
        ),
        ACCAirFilterEntry(
            application: "DODGE DART '15-'13",
            framPartNumber: "CA11431",
            crossReferences: ["champ": "AF5219", "purolator": "A26281", "wix": "WA10008"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CR-V '14-'12",
            framPartNumber: "CA11258",
            crossReferences: ["champ": "AF5210", "purolator": "A36274", "wix": "49630"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN VERSA 1.6L '19-'12",
            framPartNumber: "CA11215",
            crossReferences: ["champ": "AF5207", "performax": "PA-598", "purolator": "A16202", "wix": "49038"]
        ),
        ACCAirFilterEntry(
            application: "VW JETTA 2.0L NAT. ASP. (CBPA) '17-'11",
            framPartNumber: "CA9800",
            crossReferences: ["champ": "AF3611", "purolator": "A90003", "wix": "49013"]
        ),
        ACCAirFilterEntry(
            application: "LAND ROVER LR4, RANGE ROVER 5.0L '18-'10",
            framPartNumber: "CA11062",
            crossReferences: ["wix": "49593"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET MALIBU 2.0L TURBO '15-'13 (BUICK REGAL)",
            framPartNumber: "CA11251",
            crossReferences: ["champ": "AF3174", "purolator": "A46279", "wix": "WA10253"]
        ),
        ACCAirFilterEntry(
            application: "LAND ROVER LR2, RANGE ROVER EVOQUE '17-'13",
            framPartNumber: "CA11485",
            crossReferences: ["champ": "AF3615", "wix": "WA10007"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET SPARK '13",
            framPartNumber: "CA11469",
            crossReferences: ["champ": "AF5221", "purolator": "A26277", "wix": "49264"]
        ),
        ACCAirFilterEntry(
            application: "BMW 2-,3-,4-SERIES 2.0L TURBO GAS '18-'12",
            framPartNumber: "CA11305",
            crossReferences: ["purolator": "A93618", "wix": "WA10005"]
        ),
        ACCAirFilterEntry(
            application: "BUICK ENCORE '18-'13; CHEVROLET TRAX '19",
            framPartNumber: "CA11501",
            crossReferences: ["champ": "AF3184", "purolator": "A26319", "wix": "WA10255"]
        ),
        ACCAirFilterEntry(
            application: "2014 BMW 335i/xDrive, 435i xDrive, ActiveHybrid 3, 435i",
            framPartNumber: "CA11541",
            crossReferences: ["purolator": "A59182", "wix": "WA10257"]
        ),
        ACCAirFilterEntry(
            application: "ACURA MDX 3.5L V6 '14-'15",
            framPartNumber: "CA11712",
            crossReferences: ["champ": "AF5230", "purolator": "A28168", "wix": "WA10053"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI GENESIS COUPE 2.0L TURBO '14-13",
            framPartNumber: "CA11420",
            crossReferences: ["wix": "WA10022"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI GENESIS COUPE 3.8L TURBO '14-13",
            framPartNumber: "CA11298",
            crossReferences: ["champ": "AF5217", "purolator": "A36275"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TRUCKS '19-'14",
            framPartNumber: "CA11895",
            crossReferences: ["champ": "AF5240", "purolator": "A58172", "wix": "WA10085"]
        ),
        ACCAirFilterEntry(
            application: "BMW X5 3.0L DIESEL '14-'09",
            framPartNumber: "CA11013",
            crossReferences: ["purolator": "A25899", "wix": "49342"]
        ),
        ACCAirFilterEntry(
            application: "BMW X6 3.0L '12-'08, X5 & X3 (N55) '12-'11, 740 '12-'11, 535 GT, 640i '19-12",
            framPartNumber: "CA11118",
            crossReferences: ["champ": "AF3917", "purolator": "A45900", "wix": "49555"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN ARMADA 5.6L '19-'18; INFINITI QX56 '13-'11, INFINITY QX80 5.6L '19-15",
            framPartNumber: "CA11002",
            crossReferences: ["champ": "AF5193", "wix": "WA10298"]
        ),
        ACCAirFilterEntry(
            application: "JEEP CHEROKEE 2.4L/3.2L '18-'14",
            framPartNumber: "CA11877",
            crossReferences: ["champ": "AF5233", "purolator": "A38189", "wix": "WA10096"]
        ),
        ACCAirFilterEntry(
            application: "KIA SPORTAGE 2.0L TURBO, '11-'17",
            framPartNumber: "CA11421",
            crossReferences: ["champ": "AF5215", "purolator": "A28152", "wix": "49047"]
        ),
        ACCAirFilterEntry(
            application: "MERCEDES C250 & SLK250, 1.8L TURBO, '12-'14",
            framPartNumber: "CA11453",
            crossReferences: ["wix": "49094"]
        ),
        ACCAirFilterEntry(
            application: "FORD CROWN VICTORIA POLICE INTERCEPTOR '09-'06",
            framPartNumber: "CA5056",
            crossReferences: ["champ": "AF3955", "performax": "PA-456", "purolator": "A35468", "super tech": "1320", "wix": "46814"]
        ),
        ACCAirFilterEntry(
            application: "FORD TRANSIT VAN '19-'15",
            framPartNumber: "CA11946",
            crossReferences: ["champ": "AF9916", "purolator": "A48225", "wix": "WA10316"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER 200 2.4L L4 '17- '15",
            framPartNumber: "CA11948",
            crossReferences: ["champ": "AF5239", "purolator": "A28163", "wix": "WA10296"]
        ),
        ACCAirFilterEntry(
            application: "GMC CANYON '19-'15, CHEVROLET COLORADO '19-'15",
            framPartNumber: "CA11959",
            crossReferences: ["champ": "AF3195", "purolator": "A41457", "wix": "WA10256"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI LANCER, OUTLANDER & SPORT '17-12",
            framPartNumber: "CA10910",
            crossReferences: ["champ": "AF5231", "purolator": "A31397", "wix": "WA10058"]
        ),
        ACCAirFilterEntry(
            application: "FORD MUSTANG '19-'15",
            framPartNumber: "CA11958",
            crossReferences: ["champ": "AF9918", "purolator": "A48156", "wix": "WA10315"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN ROGUE '19-'14",
            framPartNumber: "CA11858",
            crossReferences: ["champ": "AF5235", "performax": "PA630", "purolator": "A28177", "super tech": "2775", "wix": "WA10215"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SONATA 2.4L '19-'15",
            framPartNumber: "CA11942",
            crossReferences: ["champ": "AF5244", "purolator": "A38195", "wix": "WA10127"]
        ),
        ACCAirFilterEntry(
            application: "KIA SEDONA, SORENTO 3.3L '19-'14; HYUNDAI SANTA FE",
            framPartNumber: "CA11943",
            crossReferences: ["champ": "AF5245", "purolator": "A39155", "wix": "WA10271"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CR-V 2.4L '15",
            framPartNumber: "CA11945",
            crossReferences: ["champ": "AF5246", "purolator": "A38197", "wix": "WA10269"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI ELANTRA 1.8L '15-'11 (FORTE '17-'14)",
            framPartNumber: "CA11053",
            crossReferences: ["champ": "AF5251", "purolator": "A26166", "wix": "49480"]
        ),
        ACCAirFilterEntry(
            application: "HONDA PILOT 3.5L '19- '16 (ACURA MDX); RIDGELINE '19-",
            framPartNumber: "CA11876",
            crossReferences: ["champ": "AF5266", "purolator": "A38223", "wix": "WA10339"]
        ),
        ACCAirFilterEntry(
            application: "JEEP RENEGADE '19-'15",
            framPartNumber: "CA12066",
            crossReferences: ["champ": "AF5258", "purolator": "A39166", "wix": "46462"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC 2.0L '19-'16",
            framPartNumber: "CA12051",
            crossReferences: ["champ": "AF5264", "purolator": "A29151", "wix": "WA10416"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC 1.5L '19-'16",
            framPartNumber: "CA12050",
            crossReferences: ["champ": "AF5263", "purolator": "A39183", "wix": "WA10417"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET MALIBU 1.5 & 1.8 '18-'16",
            framPartNumber: "CA12085",
            crossReferences: ["champ": "AF3208", "purolator": "A49146", "wix": "WA10414"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI ELENTRA ,19-'17",
            framPartNumber: "CA12057",
            crossReferences: ["champ": "AF5265", "purolator": "A49179", "wix": "WA10420"]
        ),
        ACCAirFilterEntry(
            application: "FORD F-250 6.2 GAS '19-'17",
            framPartNumber: "CA12183",
            crossReferences: ["champ": "AF6928", "purolator": "A48220", "wix": "WA10697"]
        ),
        ACCAirFilterEntry(
            application: "FORD F-250 6.7 DIESEL '19-'17",
            framPartNumber: "CA12182",
            crossReferences: ["champ": "LAF6927", "purolator": "A48219", "wix": "WA10679"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CR-V 2.4 '18-17",
            framPartNumber: "CA12259",
            crossReferences: [:]
        ),
        ACCAirFilterEntry(
            application: "MERCEDES-BENZ C300/E300/GLC300/SLC300 2.0L '18-'15",
            framPartNumber: "CA11759",
            crossReferences: ["champ": "AF3628", "wix": "WA10548"]
        ),
        ACCAirFilterEntry(
            application: "MERCEDES VARIOUS '12-'98",
            framPartNumber: "CA8768",
            crossReferences: ["champ": "AF7987", "performax": "PA-423", "purolator": "A34838", "wix": "46799"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN SENTRA '88-'82; SUBARU JUSTY '91-'87",
            framPartNumber: "CA353",
            crossReferences: ["champ": "AF92", "performax": "PA-25", "purolator": "A30017", "wix": "42906"]
        ),
        ACCAirFilterEntry(
            application: "FORD / MERCURY VARIOUS V8 '91-'72",
            framPartNumber: "CA351",
            crossReferences: ["champ": "AF97", "performax": "PA-16", "purolator": "A40113", "wix": "42073"]
        ),
        ACCAirFilterEntry(
            application: "AUDI '81-'79; EAGLE '92-'88; JEEP WRANGLER '95-'87; VW '92-'72",
            framPartNumber: "CA3373",
            crossReferences: ["champ": "AF296", "performax": "PA-115", "purolator": "A11149", "wix": "42170"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA P/U 4-2.4L 22R '90-'71",
            framPartNumber: "CA2719B",
            crossReferences: ["champ": "AF584", "performax": "PA-114", "purolator": "A40124", "wix": "46024"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD 4CYL '83-'79, MAZDA B-SERIES 4CYL '92-",
            framPartNumber: "CA2740",
            crossReferences: ["champ": "AF307", "performax": "PA-110", "purolator": "A40016", "wix": "42349"]
        ),
        ACCAirFilterEntry(
            application: "FORD E-SERIES '91-'88 & F-SERIES '94-'88 7.3L DIESEL",
            framPartNumber: "CA3501",
            crossReferences: ["champ": "LAF388", "performax": "PA-130", "purolator": "A52923", "wix": "46255"]
        ),
        ACCAirFilterEntry(
            application: "GM V6 2.8L '86-'80",
            framPartNumber: "CA3537",
            crossReferences: ["champ": "AF735", "performax": "PA-21", "purolator": "A43138", "wix": "42039"]
        ),
        ACCAirFilterEntry(
            application: "DODGE CARAVAN '95-'84 (TOWN & COUNTRY, VOYAGER)",
            framPartNumber: "CA3559",
            crossReferences: ["champ": "AF602", "performax": "PA-123", "purolator": "A13192", "wix": "46120"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET ASTRO '94-'85 (SAFARI)",
            framPartNumber: "CA3588",
            crossReferences: ["champ": "AF773", "performax": "PA-108", "purolator": "A43195", "wix": "46040"]
        ),
        ACCAirFilterEntry(
            application: "GM VARIOUS '93-'82",
            framPartNumber: "CA3647",
            crossReferences: ["champ": "AF785", "performax": "PA-109", "purolator": "A33380", "wix": "46036"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET V8 P/U & VANS '91-'79 (GMC)",
            framPartNumber: "CA3549",
            crossReferences: ["champ": "AF753", "performax": "PA-106", "purolator": "A53384", "wix": "46220"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TERCEL '88-'80 (COROLLA)",
            framPartNumber: "CA3566",
            crossReferences: ["champ": "AF142", "performax": "PA-124", "purolator": "A43398", "wix": "46007"]
        ),
        ACCAirFilterEntry(
            application: "VOLVO 200-SERIES '93-'75",
            framPartNumber: "CA4365",
            crossReferences: ["champ": "AF297", "performax": "PA-222", "purolator": "A23436", "wix": "46111"]
        ),
        ACCAirFilterEntry(
            application: "DODGE RAM GAS/FLEX FUEL '19-'02",
            framPartNumber: "CA11960",
            crossReferences: ["champ": "AF3590", "performax": "PA-271", "purolator": "A35462", "wix": "42725"]
        ),
        ACCAirFilterEntry(
            application: "DODGE CARAVAN '00-'87 (TOWN & COUNTRY, VOYAGER)",
            framPartNumber: "CA3660",
            crossReferences: ["champ": "AF1031", "performax": "PA-117", "purolator": "A23465", "wix": "42133"]
        ),
        ACCAirFilterEntry(
            application: "DODGE RAM 50 4CYL '89-'83 (MIGHTY MAX)",
            framPartNumber: "CA4325",
            crossReferences: ["champ": "AF604", "performax": "PA-144", "purolator": "A43467", "wix": "46042"]
        ),
        ACCAirFilterEntry(
            application: "FORD MUSTANG 4CYL '93-'87, TEMPO & TOPAZ '91-'84",
            framPartNumber: "CA3717",
            crossReferences: ["champ": "AF971", "performax": "PA-126", "purolator": "A33472", "wix": "46132"]
        ),
        ACCAirFilterEntry(
            application: "BMW VARIOUS 8-,7-,5-,3-SERIES '97-'86",
            framPartNumber: "CA4576",
            crossReferences: ["champ": "AF355", "performax": "PA-326", "purolator": "A43558", "wix": "46221"]
        ),
        ACCAirFilterEntry(
            application: "ACURA INTEGRA 1.6L '89-'86, HONDA CIVIC, CRX 1.5L '87-",
            framPartNumber: "CA4381",
            crossReferences: ["champ": "AF366", "performax": "PA-321", "purolator": "A13576", "wix": "46149"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CAVALIER '05-'92, PONTIAC SUNFIRE '05-'95",
            framPartNumber: "CA3916",
            crossReferences: ["champ": "AF974", "performax": "PA-137", "purolator": "A33590", "wix": "46139"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER LEBARON '93-'86 (DAYTONA, SHADOW)",
            framPartNumber: "CA3814",
            crossReferences: ["champ": "AF611", "performax": "PA-134", "purolator": "A33591", "wix": "46084"]
        ),
        ACCAirFilterEntry(
            application: "FORD WINDSTAR '00-'95, TAURUS '95-'86",
            framPartNumber: "CA5058",
            crossReferences: ["champ": "AF1043", "performax": "PA-138", "purolator": "A23592", "wix": "46126"]
        ),
        ACCAirFilterEntry(
            application: "FORD MUSTANG V8 5.0L '93-'86",
            framPartNumber: "CA5057",
            crossReferences: ["champ": "AF1042", "performax": "PA-145", "purolator": "A33593", "wix": "46128"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN / SUBARU / INFINITI VARIOUS '19-'81",
            framPartNumber: "CA4309",
            crossReferences: ["champ": "AF293", "performax": "PA-153", "purolator": "A24278", "super tech": "2750", "wix": "46116"]
        ),
        ACCAirFilterEntry(
            application: "HONDA PRELUDE 1.8L 2BBL '87-'83",
            framPartNumber: "CA4779",
            crossReferences: ["champ": "AF661", "performax": "PA-328", "purolator": "A34279", "wix": "42224"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA CAMRY 4CYL 2.0L '91-'83",
            framPartNumber: "CA4778",
            crossReferences: ["champ": "AF360", "performax": "PA-165", "purolator": "A24297", "wix": "46147"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA CELICA 22REC '85-'83 (P-UP, SUPRA)",
            framPartNumber: "CA3688",
            crossReferences: ["champ": "AF411", "performax": "PA-291", "purolator": "A24298", "wix": "46202"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA 4RUNNER 4CYL 2.4L '89-'85",
            framPartNumber: "CA4830",
            crossReferences: ["champ": "AF358", "performax": "PA-167", "purolator": "A24299", "wix": "46146"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC, CRX '87-'84",
            framPartNumber: "CA4958",
            crossReferences: ["champ": "AF663", "performax": "PA-143", "purolator": "A44327", "wix": "46089"]
        ),
        ACCAirFilterEntry(
            application: "ISUZU I-MARK '89-'85",
            framPartNumber: "CA4938",
            crossReferences: ["champ": "AF375", "performax": "PA-170", "purolator": "A34338", "wix": "42347"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CAMARO '92-'85",
            framPartNumber: "CA3915",
            crossReferences: ["champ": "AF918", "performax": "PA-149", "purolator": "A24339", "wix": "46140"]
        ),
        ACCAirFilterEntry(
            application: "FORD CROWN VICTORIA '11-'87 (TOWN CAR, GRAND MARQUIS)",
            framPartNumber: "CA5056",
            crossReferences: ["champ": "AF1032A", "performax": "PA-139", "purolator": "A24343", "super tech": "1320", "wix": "46134"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CAVALIER '89-'87, PONTIAC GRAND AM '87-'85",
            framPartNumber: "CA3903",
            crossReferences: ["champ": "AF875", "performax": "PA-136", "purolator": "A14346", "wix": "46138"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CAVALIER V6 '94-'85, PONTIAC SUNBIRD '94-",
            framPartNumber: "CA3924",
            crossReferences: ["champ": "AF905", "performax": "PA-135", "purolator": "A14347", "wix": "46179"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD FI '89-'86",
            framPartNumber: "CA6304",
            crossReferences: ["champ": "AF363", "performax": "PA-152", "purolator": "A24355", "wix": "46203"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD CARB '89-'86",
            framPartNumber: "CA6305",
            crossReferences: ["champ": "AF665", "performax": "PA-151", "purolator": "A34356", "wix": "42218"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA P/U '95-'88, CRESSIDA '92-'85",
            framPartNumber: "CA4939",
            crossReferences: ["champ": "AF359", "performax": "PA-169", "purolator": "A34361", "wix": "42333"]
        ),
        ACCAirFilterEntry(
            application: "DODGE DAKOTA '11-'97, RAM P/U '01-'94, JEEP CHEROKEE '01-'87",
            framPartNumber: "CA3901",
            crossReferences: ["champ": "AF7877", "performax": "PA-150", "purolator": "A24372", "wix": "46077"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SONATA '98-'89, DODGE 2000 GTX '90",
            framPartNumber: "CA6362",
            crossReferences: ["champ": "AF252", "performax": "PA-166", "purolator": "A24375", "wix": "46264"]
        ),
        ACCAirFilterEntry(
            application: "FORD P/U & VANS '97-'87",
            framPartNumber: "CA6366",
            crossReferences: ["champ": "AF1046", "performax": "PA-142", "purolator": "A24378", "wix": "46174"]
        ),
        ACCAirFilterEntry(
            application: "FORD ESCORT 1.9L '90-'87",
            framPartNumber: "CA6367",
            crossReferences: ["champ": "AF1048", "performax": "PA-146", "purolator": "A44379", "wix": "46171"]
        ),
        ACCAirFilterEntry(
            application: "VW PASSAT '97-'90, AUDI A6 '98-'95",
            framPartNumber: "CA6545",
            crossReferences: ["champ": "AF386", "performax": "PA-164", "purolator": "A24409", "wix": "46240"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TERCEL (CARB) '90-'87",
            framPartNumber: "CA4940",
            crossReferences: ["champ": "AF370", "performax": "PA-171", "purolator": "A44467", "wix": "46183"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA RAV4 '00-'96, CELICA '93-'87",
            framPartNumber: "CA6395",
            crossReferences: ["champ": "AF351", "performax": "PA-168", "purolator": "A24468", "wix": "46244"]
        ),
        ACCAirFilterEntry(
            application: "ACURA LEGEND '90-'86",
            framPartNumber: "CA6308",
            crossReferences: ["champ": "AF367", "performax": "PA-336", "purolator": "A14470", "wix": "42219"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA 323 '87-'85, MERCURY CAPRI '94-'91",
            framPartNumber: "CA4383",
            crossReferences: ["champ": "AF280", "performax": "PA-156", "purolator": "A24471", "wix": "46119"]
        ),
        ACCAirFilterEntry(
            application: "VOLVO S90/V90 '98, 960 '97-'92",
            framPartNumber: "CA4568",
            crossReferences: ["champ": "AF294", "performax": "PA-324", "purolator": "A34475", "wix": "46198"]
        ),
        ACCAirFilterEntry(
            application: "BUICK LESABRE / PARK AVENUE '05-'92 (BONNEVILLE)",
            framPartNumber: "CA6479",
            crossReferences: ["champ": "AF1096", "performax": "PA-162", "purolator": "A34479", "wix": "46153"]
        ),
        ACCAirFilterEntry(
            application: "HONDA PRELUDE CARB '90-'88",
            framPartNumber: "CA6539",
            crossReferences: ["champ": "AF232", "performax": "PA-355", "purolator": "A34485", "wix": "46216"]
        ),
        ACCAirFilterEntry(
            application: "HONDA PRELUDE FI '91-'88",
            framPartNumber: "CA6543",
            crossReferences: ["champ": "AF233", "performax": "PA-356", "purolator": "A34486", "wix": "46277"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC/CRX FI '91-'88",
            framPartNumber: "CA6333",
            crossReferences: ["champ": "AF234", "performax": "PA-159", "purolator": "A34487", "wix": "46158"]
        ),
        ACCAirFilterEntry(
            application: "FORD PROBE '92-'89, MAZDA 626 & MX-6 '92-'88",
            framPartNumber: "CA6541",
            crossReferences: ["champ": "AF241", "performax": "PA-157", "purolator": "A24490", "wix": "46156"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA COROLLA CARB '89-'88",
            framPartNumber: "CA6544",
            crossReferences: ["champ": "AF371", "performax": "PA-357", "purolator": "A44600", "wix": "46229"]
        ),
        ACCAirFilterEntry(
            application: "DODGE P/U & VANS '90-'88",
            framPartNumber: "CA6334",
            crossReferences: ["champ": "AF401", "performax": "PA-160", "purolator": "A54609", "wix": "46152"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI SWIFT '97-'89 (GEO METRO)",
            framPartNumber: "CA6376",
            crossReferences: ["champ": "AF415", "performax": "PA-182", "purolator": "A34613", "wix": "46186"]
        ),
        ACCAirFilterEntry(
            application: "VW & AUDI 2.0L DI '18-'09; VW JETTA 1.9L DIESEL '06-'05",
            framPartNumber: "CA9711",
            crossReferences: ["champ": "AF3896", "performax": "PA-572", "purolator": "A14622", "wix": "49020"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA MPV '98-'89",
            framPartNumber: "CA6558",
            crossReferences: ["champ": "AF545", "performax": "PA-183", "purolator": "A34625", "wix": "46148"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN SENTRA '90-'89",
            framPartNumber: "CA6619",
            crossReferences: ["champ": "AF289", "performax": "PA-185", "purolator": "A44626", "wix": "46190"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI VAN '90-'87",
            framPartNumber: "CA6389",
            crossReferences: ["champ": "AF253", "performax": "PA-350", "purolator": "A24630", "wix": "46265"]
        ),
        ACCAirFilterEntry(
            application: "FORD THUNDERBIRD '97-'89 (COUGAR)",
            framPartNumber: "CA6555",
            crossReferences: ["champ": "AF1061", "performax": "PA-163", "purolator": "A44632", "wix": "46093"]
        ),
        ACCAirFilterEntry(
            application: "PONTIAC GRAND PRIX V6 '93-'89 (REGAL, LUMINA)",
            framPartNumber: "CA6626",
            crossReferences: ["champ": "AF1129", "performax": "PA-155", "purolator": "A24633", "wix": "46088"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET BERETTA '93-'89 (CORSICA)",
            framPartNumber: "CA6625",
            crossReferences: ["champ": "AF1111", "performax": "PA-158", "purolator": "A24636", "wix": "46159"]
        ),
        ACCAirFilterEntry(
            application: "ACURA INTEGRA 1.8L '93-'90",
            framPartNumber: "CA6937",
            crossReferences: ["champ": "AF7824", "performax": "PA-176", "purolator": "A24642", "wix": "46062"]
        ),
        ACCAirFilterEntry(
            application: "GMC, GEO TRACKER '95-'89",
            framPartNumber: "CA6664",
            crossReferences: ["champ": "AF7837", "performax": "PA-225", "purolator": "A44643", "wix": "46082"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TACOMA 4CYL '04-'95, 4RUNNER '00-'89",
            framPartNumber: "CA6690",
            crossReferences: ["champ": "AF7816", "performax": "PA-177", "purolator": "A24645", "super tech": "3330", "wix": "46162"]
        ),
        ACCAirFilterEntry(
            application: "LEXUS LS400 '00-'90",
            framPartNumber: "CA6821",
            crossReferences: ["champ": "AF7827", "performax": "PA-367", "purolator": "A44646", "wix": "46058"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA MIATA '97-'90, FORD ESCORT '96-'91",
            framPartNumber: "CA6828",
            crossReferences: ["champ": "AF7826", "performax": "PA-178", "purolator": "A24648", "wix": "46097"]
        ),
        ACCAirFilterEntry(
            application: "SATURN S-SERIES '94-'91",
            framPartNumber: "CA7098",
            crossReferences: ["champ": "AF7835", "performax": "PA-174", "purolator": "A14649", "wix": "46107"]
        ),
        ACCAirFilterEntry(
            application: "SATURN S-SERIES 4CYL 1.9L '02-'91",
            framPartNumber: "CA7094",
            crossReferences: ["champ": "AF7836", "performax": "PA-175", "purolator": "A14650", "wix": "46108"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CORVETTE '96-'90, PONTIAC FIREBIRD '97-'96",
            framPartNumber: "CA7007",
            crossReferences: ["champ": "AF1097", "performax": "PA-376", "purolator": "A44655", "wix": "46323"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CAPRICE '93-'91",
            framPartNumber: "CA7017",
            crossReferences: ["champ": "AF1135", "performax": "PA-173", "purolator": "A14656", "wix": "46246"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN FRONTIER 2.4L '04-'98, X-TERRA '04-'00, D21 P/U '97-'90",
            framPartNumber: "CA6850",
            crossReferences: ["champ": "AF7825", "performax": "PA-193", "purolator": "A54669", "wix": "46027"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD 2.2L '93-90",
            framPartNumber: "CA6807",
            crossReferences: ["champ": "AF7828", "performax": "PA-172", "purolator": "A24680", "wix": "46064"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA 3 '13-'04, 5 '13-'06",
            framPartNumber: "CA9898",
            crossReferences: ["champ": "AF3974", "performax": "PA-523", "purolator": "A44688", "wix": "42612"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA AVALON '04-'95, SOLARA '03-'99, CAMRY '01-'92",
            framPartNumber: "CA7351",
            crossReferences: ["champ": "AF7841", "performax": "PA-179", "purolator": "A24690", "wix": "46017"]
        ),
        ACCAirFilterEntry(
            application: "LAND ROVER LR2 '11-'08; CADILLAC CTS-V '07-'04",
            framPartNumber: "CA10432",
            crossReferences: ["champ": "AF1623", "purolator": "A24691", "wix": "42827"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI FORENZA 2.0L '08-'04, RENO '08-'05",
            framPartNumber: "CA10193",
            crossReferences: ["champ": "AF3981", "performax": "PA-512", "purolator": "A34711", "wix": "42826"]
        ),
        ACCAirFilterEntry(
            application: "FORD TAURUS '99-'96 (SABLE), TEMPO '94-'92 (TOPAZ)",
            framPartNumber: "CA7365",
            crossReferences: ["champ": "AF1630", "performax": "PA-180", "purolator": "A24712", "wix": "46051"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI 3000GT '99-'91, DIAMANTE, MIGHTY MAX '96-'92, DODGE STEALTH '96-'91",
            framPartNumber: "CA7142",
            crossReferences: ["champ": "AF7833", "performax": "PA-211", "purolator": "A34715", "wix": "46057"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TERCEL '98-'91",
            framPartNumber: "CA7167",
            crossReferences: ["champ": "AF7832", "performax": "PA-184", "purolator": "A34717", "wix": "46083"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI ECLIPSE '05-'95 (GALANT, SEBRING)",
            framPartNumber: "CA7344",
            crossReferences: ["champ": "AF7843", "performax": "PA-197", "purolator": "A24720", "wix": "46028"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA COROLLA '02-'93, MAZDA MILLENIA V6 2.3L '02-",
            framPartNumber: "CA5466",
            crossReferences: ["champ": "AF7892", "performax": "PA-181", "purolator": "A24722", "super tech": "1550", "wix": "46273"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN (SUZUKI) TRUCKS & SUVS 6 & 8 CYL '19-'04 (JEEP GRAND CHEROKEE '04-'93)",
            framPartNumber: "CA7440",
            crossReferences: ["champ": "AF7845", "performax": "PA-186", "purolator": "A44727", "wix": "46213"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI XL-7, '04-'06",
            framPartNumber: "CA10543",
            crossReferences: ["champ": "AF3991", "purolator": "A44729", "wix": "42737"]
        ),
        ACCAirFilterEntry(
            application: "HONDA PRELUDE '01-'92",
            framPartNumber: "CA7369",
            crossReferences: ["champ": "AF7868", "performax": "PA-229", "purolator": "A24730", "wix": "46110"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET ASTRO '05-'92 (SAFARI), BLAZER '05-'95",
            framPartNumber: "CA7421",
            crossReferences: ["champ": "AF7863", "performax": "PA-189", "purolator": "A24731", "wix": "46117"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC '95-'92, DELSOL '97-'93",
            framPartNumber: "CA7174",
            crossReferences: ["champ": "AF7842", "performax": "PA-192", "purolator": "A34799", "wix": "46026"]
        ),
        ACCAirFilterEntry(
            application: "INFINITI FX45 '08-'03, M45 '04-'03, Q45 '06-'90",
            framPartNumber: "CA6849",
            crossReferences: ["champ": "AF7831", "performax": "PA-369", "purolator": "A24807", "wix": "46053"]
        ),
        ACCAirFilterEntry(
            application: "ACURA TL 3.2L '98-'96, LEGEND 3.2L '95-'91",
            framPartNumber: "CA7224",
            crossReferences: ["champ": "AF7839", "performax": "PA-378", "purolator": "A44808", "wix": "46092"]
        ),
        ACCAirFilterEntry(
            application: "ACURA TL 2.5L '98-'95, VIGOR 2.5L '94-'91",
            framPartNumber: "CA7284",
            crossReferences: ["champ": "AF7838", "performax": "PA-381", "purolator": "A34809", "wix": "46021"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER CONCORD '97-'93 (INTREPID, VISION)",
            framPartNumber: "CA7414",
            crossReferences: ["champ": "AF7862", "performax": "PA-190", "purolator": "A24819", "wix": "46080"]
        ),
        ACCAirFilterEntry(
            application: "LINCOLN MARK VIII '98-'93",
            framPartNumber: "CA7666",
            crossReferences: ["champ": "AF7871", "performax": "PA-391", "purolator": "A34826", "wix": "46052"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN QUEST '02-'93 (VILLAGER)",
            framPartNumber: "CA7628",
            crossReferences: ["champ": "AF7857", "performax": "PA-202", "purolator": "A24831", "wix": "46095"]
        ),
        ACCAirFilterEntry(
            application: "FORD PROBE '97-'93 (626, MX-6)",
            framPartNumber: "CA7426",
            crossReferences: ["champ": "AF7858", "performax": "PA-191", "purolator": "A24832", "wix": "46098"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI MIRAGE '96-'93 (SUMMIT); PLYMOUTH COLT",
            framPartNumber: "CA7630",
            crossReferences: ["champ": "AF7861", "performax": "PA-223", "purolator": "A34839", "wix": "46271"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA MX3 '96-'92",
            framPartNumber: "CA7368",
            crossReferences: ["champ": "AF7869", "performax": "PA-384", "purolator": "A34849", "wix": "46031"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET VANS '02-'96 (CAMARO, FIREBIRD '02-'98), CORVETTE '04-'97",
            framPartNumber: "CA3914",
            crossReferences: ["champ": "AF1622", "performax": "PA-196", "purolator": "A34852", "wix": "46144"]
        ),
        ACCAirFilterEntry(
            application: "ACURA INTEGRA 1.8L '01-'94",
            framPartNumber: "CA7600",
            crossReferences: ["champ": "AF7875", "performax": "PA-221", "purolator": "A54855", "wix": "46398"]
        ),
        ACCAirFilterEntry(
            application: "FORD CONTOUR 2.0L '00-'95 (MYSTIQUE)",
            framPartNumber: "CA7738",
            crossReferences: ["champ": "AF1612", "performax": "PA-218", "purolator": "A24858", "wix": "46349"]
        ),
        ACCAirFilterEntry(
            application: "FORD CONTOUR 2.5L '00-'95 (MYSTIQUE)",
            framPartNumber: "CA7737",
            crossReferences: ["champ": "AF1613", "performax": "PA-224", "purolator": "A24859", "wix": "46339"]
        ),
        ACCAirFilterEntry(
            application: "VOLVO C70 '04-'98, S70/V70 '00-'98, 850 '97-'93",
            framPartNumber: "CA5436",
            crossReferences: ["champ": "AF7912", "performax": "PA-332", "purolator": "A34862", "wix": "42177"]
        ),
        ACCAirFilterEntry(
            application: "SAAB 9-3 '11-'03",
            framPartNumber: "CA9646",
            crossReferences: ["champ": "AF3966", "purolator": "A34868", "wix": "46915"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI SIDEKICK '98-'92",
            framPartNumber: "CA7617",
            crossReferences: ["champ": "AF7870", "performax": "PA-215", "purolator": "A14869", "wix": "46207"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD '97-'94, ODYSSEY, '98-'95",
            framPartNumber: "CA7420",
            crossReferences: ["champ": "AF7880", "performax": "PA-199", "purolator": "A24873", "wix": "46303"]
        ),
        ACCAirFilterEntry(
            application: "FORD MUSTANG V6 '04-'94,CONTOUR SVT '00-'98",
            framPartNumber: "CA7730",
            crossReferences: ["champ": "AF7874", "performax": "PA-187", "purolator": "A34877", "wix": "46289"]
        ),
        ACCAirFilterEntry(
            application: "FORD E- & F-SERIES '19-'97 (NAVIGATOR), MUSTANG V8",
            framPartNumber: "CA8039",
            crossReferences: ["champ": "AF1615", "performax": "PA-206", "purolator": "A34878", "wix": "46418"]
        ),
        ACCAirFilterEntry(
            application: "FORD WINDSTAR 3.8L '03-'96, RANGER '97-'95",
            framPartNumber: "CA7774",
            crossReferences: ["champ": "AF7882", "performax": "PA-188", "purolator": "A34879", "wix": "46406"]
        ),
        ACCAirFilterEntry(
            application: "GM V6 '09-'94, 4.0L & 4.6L V8 '09-'98; CHEVROLET MALIBU '08-'04",
            framPartNumber: "CA7597",
            crossReferences: ["champ": "AF7872", "performax": "PA-26", "purolator": "A24880", "wix": "46302"]
        ),
        ACCAirFilterEntry(
            application: "PONTIAC GRAND AM '98-'94 (SKYLARK, BERETTA, ACHIEVA)",
            framPartNumber: "CA7598",
            crossReferences: ["champ": "AF7873", "performax": "PA-27", "purolator": "A24881", "wix": "46301"]
        ),
        ACCAirFilterEntry(
            application: "GEO PRIZM LSI '97-'93",
            framPartNumber: "CA8010",
            crossReferences: ["champ": "AF7865", "performax": "PA-213", "purolator": "A24882", "wix": "46306"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET TRUCKS '02-'92 (W/FOAM)",
            framPartNumber: "CA8127",
            crossReferences: ["champ": "AF1236", "performax": "PA-226", "purolator": "A34883", "wix": "46316"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TACOMA V6 '04-'95, LEXUS SC300 & 400 '00-'92",
            framPartNumber: "CA7626",
            crossReferences: ["champ": "AF7867", "performax": "PA-216", "purolator": "A34886", "wix": "46109"]
        ),
        ACCAirFilterEntry(
            application: "VW GOLF, JETTA '99-'93",
            framPartNumber: "CA7431",
            crossReferences: ["champ": "AF7849", "performax": "PA-238", "purolator": "A34995", "wix": "46327"]
        ),
        ACCAirFilterEntry(
            application: "FORD F-SERIES 7.3L TD '97-'94",
            framPartNumber: "CA7438",
            crossReferences: ["champ": "LAF1617", "performax": "PA-201", "purolator": "A25042", "wix": "46417"]
        ),
        ACCAirFilterEntry(
            application: "FORD E-SERIES 7.3L TURBO DIESEL '03-'95",
            framPartNumber: "CA7614",
            crossReferences: ["champ": "AF1618", "performax": "PA-212", "purolator": "A25043", "wix": "46390"]
        ),
        ACCAirFilterEntry(
            application: "DODGE STRATUS '00-'95 (CIRRUS, SEBRING, BREEZE)",
            framPartNumber: "CA7432",
            crossReferences: ["champ": "AF7879", "performax": "PA-200", "purolator": "A25048", "wix": "46425"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA PROTEGE '03-'95",
            framPartNumber: "CA5595",
            crossReferences: ["champ": "AF7893", "performax": "PA-228", "purolator": "A25049", "wix": "46105"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI MONTERO SPORT '04-'99, MONTERO '00-'95",
            framPartNumber: "CA7605",
            crossReferences: ["champ": "AF7876", "performax": "PA-388", "purolator": "A35050", "wix": "46308"]
        ),
        ACCAirFilterEntry(
            application: "FORD ASPIRE '97-'94",
            framPartNumber: "CA7755",
            crossReferences: ["champ": "AF1606", "performax": "PA-393", "purolator": "A25051", "wix": "46002"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD V6 '97-'95, ACURA CL V6 '99-'97",
            framPartNumber: "CA8033",
            crossReferences: ["champ": "AF7891", "performax": "PA-397", "purolator": "A25065", "wix": "46395"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI ACCENT '99-'95",
            framPartNumber: "CA7775",
            crossReferences: ["champ": "AF7909", "performax": "PA-234", "purolator": "A25076", "wix": "46104"]
        ),
        ACCAirFilterEntry(
            application: "LEXUS GS300 '97-'93",
            framPartNumber: "CA8094",
            crossReferences: ["champ": "AF7866", "performax": "PA-402", "purolator": "A35078", "wix": "46331"]
        ),
        ACCAirFilterEntry(
            application: "JEEP WRANGLER '06-'97 (TJ)",
            framPartNumber: "CA8205",
            crossReferences: ["champ": "AF7910", "performax": "PA-227", "purolator": "A25089", "wix": "46081"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET P/U '02-'96 (GMC)",
            framPartNumber: "CA8038",
            crossReferences: ["champ": "AF1300", "performax": "PA-28", "purolator": "A45090", "wix": "46440"]
        ),
        ACCAirFilterEntry(
            application: "BMW 3-SERIES '06-'92, 5-SERIES '03-'97, Z4 '06-'03",
            framPartNumber: "CA5350",
            crossReferences: ["champ": "AF7885", "performax": "PA-261", "purolator": "A45105", "wix": "46320"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC (D16Y7 ENG. CODE) '00-'96",
            framPartNumber: "CA8040",
            crossReferences: ["champ": "AF7908", "performax": "PA-214", "purolator": "A25148", "wix": "46358"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC '00-'96, CRV '01-'97",
            framPartNumber: "CA7764",
            crossReferences: ["champ": "AF7913", "performax": "PA-219", "purolator": "A35150", "wix": "46388"]
        ),
        ACCAirFilterEntry(
            application: "FORD ESCORT '02-'97",
            framPartNumber: "CA8142",
            crossReferences: ["champ": "AF1643", "performax": "PA-207", "purolator": "A35155", "wix": "46406"]
        ),
        ACCAirFilterEntry(
            application: "FORD EXPLORER SPORT TRAC '05-'01, RANGER '11-'98",
            framPartNumber: "CA8243",
            crossReferences: ["champ": "AF1658", "performax": "PA-208", "purolator": "A35192", "super tech": "1265", "wix": "46253"]
        ),
        ACCAirFilterEntry(
            application: "ACURA RL '04-'96",
            framPartNumber: "CA8188",
            crossReferences: ["champ": "AF7907", "performax": "PA-406", "purolator": "A45206", "wix": "46245"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI ELANTRA '00-'96, TIBURON '01-'97",
            framPartNumber: "CA8162",
            crossReferences: ["champ": "AF7905", "performax": "PA-246", "purolator": "A35207", "wix": "46318"]
        ),
        ACCAirFilterEntry(
            application: "SAAB 9-3 & 900 4CYL '03-'94",
            framPartNumber: "CA8099",
            crossReferences: ["champ": "AF8267", "performax": "PA-405", "purolator": "A25210", "wix": "46383"]
        ),
        ACCAirFilterEntry(
            application: "ISUZU RODEO 4CYL (VIN E) '97-'96",
            framPartNumber: "CA8068",
            crossReferences: ["champ": "AF7915", "performax": "PA-399", "purolator": "A35218", "wix": "46457"]
        ),
        ACCAirFilterEntry(
            application: "CHEV TRACKER '99-'04, SUZUKI GRAND VITARA '99-'05, SIDEKICK '96-'98, VITARA '99-'04, XL-7 '02-'03",
            framPartNumber: "CA8069",
            crossReferences: ["champ": "AF7911", "performax": "PA-270", "purolator": "A35219", "wix": "46195"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI ESTEEM '02-'95",
            framPartNumber: "CA8052",
            crossReferences: ["champ": "AF7894", "performax": "PA-398", "purolator": "A25220", "wix": "46193"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET MALIBU '03-'97, PONTIAC GRAND AM '05-'99",
            framPartNumber: "CA8221",
            crossReferences: ["champ": "AF1279", "performax": "PA-217", "purolator": "A35227", "wix": "46035"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI LANCER '11-'02, MIRAGE '02-'97, OUTLANDER '06-'03",
            framPartNumber: "CA8208",
            crossReferences: ["champ": "AF7914", "performax": "PA-407", "purolator": "A35244", "wix": "46215"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD 4CYL '02-'98",
            framPartNumber: "CA8133",
            crossReferences: ["champ": "AF7919", "performax": "PA-233", "purolator": "A25248", "wix": "46443"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD V6 '02-'98, ACURA TL '03-'99",
            framPartNumber: "CA8475",
            crossReferences: ["champ": "AF7920", "performax": "PA-235", "purolator": "A25249", "wix": "46444"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA 626 '02-'98",
            framPartNumber: "CA8547",
            crossReferences: ["champ": "AF7918", "performax": "PA-247", "purolator": "A25257", "wix": "46463"]
        ),
        ACCAirFilterEntry(
            application: "KIA SPECTRA '04-'00, SEPHIA '01-'98",
            framPartNumber: "CA8548",
            crossReferences: ["champ": "AF7944", "performax": "PA-251", "purolator": "A35258", "wix": "46462"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER 300M '04-'99 (CONCORDE, INTREPID)",
            framPartNumber: "CA8606",
            crossReferences: ["champ": "AF7917", "performax": "PA-236", "purolator": "A35265", "wix": "46472"]
        ),
        ACCAirFilterEntry(
            application: "KIA SPORTAGE 4CYL '02-'95",
            framPartNumber: "CA8121",
            crossReferences: ["champ": "AF8248", "performax": "PA-249", "purolator": "A35266", "wix": "42015"]
        ),
        ACCAirFilterEntry(
            application: "VW BEETLE '08-'98, GOLF '07-'99, JETTA '12,'05-99, AUDI TT '06-'00",
            framPartNumber: "CA8602",
            crossReferences: ["champ": "AF7935", "performax": "PA-240", "purolator": "A35267", "wix": "42472"]
        ),
        ACCAirFilterEntry(
            application: "LEXUS GS300 '05-'98",
            framPartNumber: "CA8613",
            crossReferences: ["champ": "AF5857", "performax": "PA-414", "purolator": "A35278", "wix": "46465"]
        ),
        ACCAirFilterEntry(
            application: "LEXUS LS430 '06-'01, GS400 '00-'98",
            framPartNumber: "CA8612",
            crossReferences: ["champ": "AF7943", "performax": "PA-413", "purolator": "A45279", "wix": "46464"]
        ),
        ACCAirFilterEntry(
            application: "FORD F-SERIES 7.3L TD '99 Housing #1C3Z-9600AA",
            framPartNumber: "CA8925",
            crossReferences: ["champ": "LAF1680", "performax": "PA-239", "purolator": "A35291", "wix": "46648"]
        ),
        ACCAirFilterEntry(
            application: "FORD FREESTAR '07-'04, JAGUAR S-TYPE '08-'00",
            framPartNumber: "CA8956",
            crossReferences: ["champ": "AF1679", "performax": "PA-265", "purolator": "A25301", "wix": "42341"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI DIAMANTE '04-'97",
            framPartNumber: "CA10574",
            crossReferences: ["champ": "AF7916", "performax": "PA-408", "purolator": "A35303", "wix": "46456"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA MIATA '05-'99",
            framPartNumber: "CA8601",
            crossReferences: ["champ": "AF7937", "performax": "PA-412", "purolator": "A25304", "wix": "42486"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA 4RUNNER 2.7L '10, 4.7L '09-'03, TUNDRA '06-'00",
            framPartNumber: "CA8918",
            crossReferences: ["champ": "AF7938", "performax": "PA-250", "purolator": "A35305", "wix": "42476"]
        ),
        ACCAirFilterEntry(
            application: "DODGE NEON '05-'00 (SX)",
            framPartNumber: "CA8805",
            crossReferences: ["champ": "AF7946", "performax": "PA-241", "purolator": "A25306", "wix": "42384"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET/GMC TRUCKS '19-'99; CADILLAC ESCALADE '11-02",
            framPartNumber: "CA8756",
            crossReferences: ["champ": "AF1519", "performax": "PA-237", "purolator": "A45314", "wix": "42487"]
        ),
        ACCAirFilterEntry(
            application: "FORD ESCAPE '12-'01 NON-HYBRID, TAURUS '07-'00",
            framPartNumber: "CA8997",
            crossReferences: ["champ": "AF1696", "performax": "PA-244", "purolator": "A35323", "super tech": "1255", "wix": "42385"]
        ),
        ACCAirFilterEntry(
            application: "FORD FOCUS '05-'00",
            framPartNumber: "CA8969",
            crossReferences: ["champ": "AF1688", "performax": "PA-242", "purolator": "A25324", "wix": "42524"]
        ),
        ACCAirFilterEntry(
            application: "PONTIAC GRAND PRIX V6 '09-'99",
            framPartNumber: "CA8754",
            crossReferences: ["champ": "AF1096", "performax": "PA-243", "purolator": "A35330", "super tech": "1500", "wix": "46153"]
        ),
        ACCAirFilterEntry(
            application: "SUBARU VARIOUS 2.5L & 2.2L '05-'00",
            framPartNumber: "CA9113",
            crossReferences: ["champ": "AF7965", "performax": "PA-248", "purolator": "A25353", "wix": "42728"]
        ),
        ACCAirFilterEntry(
            application: "SAAB 9-5 '10-'99",
            framPartNumber: "CA8966",
            crossReferences: ["champ": "AF7961", "performax": "PA-463", "purolator": "A25358", "wix": "42830"]
        ),
        ACCAirFilterEntry(
            application: "SATURN L-SERIES '05-'00",
            framPartNumber: "CA9286",
            crossReferences: ["champ": "AF7954", "performax": "PA-258", "purolator": "A35359", "wix": "42891"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA ECHO '06-'00, SCION XA & XB '07-'03",
            framPartNumber: "CA9115",
            crossReferences: ["champ": "AF7964", "performax": "PA-429", "purolator": "A15363", "wix": "46646"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA 6 4CYL '08-'03, MPV '06-'00",
            framPartNumber: "CA8922",
            crossReferences: ["champ": "AF7953", "performax": "PA-427", "purolator": "A35370", "wix": "42825"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER PT CRUISER '05-'01",
            framPartNumber: "CA8747",
            crossReferences: ["champ": "AF7975", "performax": "PA-264", "purolator": "A25372", "wix": "46699"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SONATA '05-'99, KIA OPTIMA '05-'02, MAGENTIS",
            framPartNumber: "CA8766",
            crossReferences: ["champ": "AF7959", "performax": "PA-254", "purolator": "A25373", "wix": "42797"]
        ),
        ACCAirFilterEntry(
            application: "VOLVO S80 '05-'99",
            framPartNumber: "CA8713",
            crossReferences: ["champ": "AF7949", "performax": "PA-416", "purolator": "A35375", "wix": "42749"]
        ),
        ACCAirFilterEntry(
            application: "JAGUAR XK8 4.0L '03-'97",
            framPartNumber: "CA8720",
            crossReferences: ["champ": "AF5848", "performax": "PA-417", "purolator": "A55380", "wix": "42461"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SANTA FE 2.7L '05-'01, 2.4L '06-'05",
            framPartNumber: "CA9441",
            crossReferences: ["champ": "AF7982", "performax": "PA-447", "purolator": "A45387", "wix": "42740"]
        ),
        ACCAirFilterEntry(
            application: "HONDA INSIGHT '05-'00",
            framPartNumber: "CA10493",
            crossReferences: ["champ": "AF7966", "performax": "PA-436", "purolator": "A25392", "wix": "46499"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA PRIUS '03-'01",
            framPartNumber: "CA9501",
            crossReferences: ["champ": "AF7978", "performax": "PA-437", "purolator": "A25393", "wix": "42306"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI XG350 '05-'02, KIA AMANTI '05-'04",
            framPartNumber: "CA9055",
            crossReferences: ["champ": "AF7983", "performax": "PA-438", "purolator": "A25394", "wix": "42727"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI TIBURON '09-'03, ELANTRA '06-'01, KIA SPECTRA '09-'04",
            framPartNumber: "CA9392",
            crossReferences: ["champ": "AF7999", "performax": "PA-439", "purolator": "A25395", "wix": "42551"]
        ),
        ACCAirFilterEntry(
            application: "DODGE JOURNEY '18-'09, CARAVAN '07-'01",
            framPartNumber: "CA10516",
            crossReferences: ["champ": "AF4048", "performax": "PA-257", "purolator": "A35396", "wix": "42389"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC, ACURA EL 1.7L '05-'01",
            framPartNumber: "CA8911",
            crossReferences: ["champ": "AF7990", "performax": "PA-259", "purolator": "A35397", "wix": "42564"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA RAV4 '05-'01",
            framPartNumber: "CA9359",
            crossReferences: ["champ": "AF7991", "performax": "PA-267", "purolator": "A25398", "wix": "46322"]
        ),
        ACCAirFilterEntry(
            application: "HONDA PILOT '09-'03; ACURA MDX '06-'01",
            framPartNumber: "CA9361",
            crossReferences: ["champ": "AF7998", "performax": "PA-443", "purolator": "A35403", "wix": "46802"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER SEBRING '05-'01 (STRATUS)",
            framPartNumber: "CA9053",
            crossReferences: ["champ": "AF7981", "performax": "PA-262", "purolator": "A25405", "wix": "46677"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI MONTERO '05-'01",
            framPartNumber: "CA9367",
            crossReferences: ["champ": "AF7988", "performax": "PA-444", "purolator": "A35410", "wix": "42369"]
        ),
        ACCAirFilterEntry(
            application: "JEEP GRAND CHEROKEE '10-'05, COMMANDER '10-'06, LIBERTY 3.7L '07-'02",
            framPartNumber: "CA8817",
            crossReferences: ["champ": "AF3588", "performax": "PA-272", "purolator": "A35414", "wix": "42329"]
        ),
        ACCAirFilterEntry(
            application: "FORD EXPLORER '10-'02 (MOUNTAINEER, AVIATOR)",
            framPartNumber: "CA9332",
            crossReferences: ["champ": "AF1695", "performax": "PA-268", "purolator": "A25418", "wix": "42484"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI ACCENT 1.6L '05-'01, 1.5L '02-'00",
            framPartNumber: "CA8970",
            crossReferences: ["champ": "AF7974", "performax": "PA-266", "purolator": "A35420", "wix": "46674"]
        ),
        ACCAirFilterEntry(
            application: "KIA RIO '05-'01",
            framPartNumber: "CA9277",
            crossReferences: ["champ": "AF7976", "performax": "PA-428", "purolator": "A35421", "wix": "46340"]
        ),
        ACCAirFilterEntry(
            application: "CHEV. MALIBU '12-'08, CADILLAC DTS '11-'06; SATURN VUE '07-'02",
            framPartNumber: "CA9492",
            crossReferences: ["champ": "AF3594", "performax": "PA-434", "purolator": "A35431", "wix": "46902"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA CAMRY HYBRID '11-'07, CAMRY '06-'02, SIENNA '10-'04, SOLARA '08-'04",
            framPartNumber: "CA9360",
            crossReferences: ["champ": "AF9010", "performax": "PA-263", "purolator": "A35432", "wix": "46673"]
        ),
        ACCAirFilterEntry(
            application: "GM RAINIER, TRAILBLAZER, ENVOY '09-'02",
            framPartNumber: "CA9345",
            crossReferences: ["champ": "AF2014", "performax": "PA-269", "purolator": "A35433", "wix": "42729"]
        ),
        ACCAirFilterEntry(
            application: "KIA SEDONA '05-'02",
            framPartNumber: "CA9555",
            crossReferences: ["champ": "AF3589", "performax": "PA-445", "purolator": "A35434", "wix": "42086"]
        ),
        ACCAirFilterEntry(
            application: "JEEP LIBERTY, WRANGLER 4CYL 2.4L '05-'02",
            framPartNumber: "CA9402",
            crossReferences: ["champ": "AF3587", "performax": "PA-430", "purolator": "A25435", "wix": "42156"]
        ),
        ACCAirFilterEntry(
            application: "VOLVO S60 & V70 '09-'01, XC70 '07-'03",
            framPartNumber: "CA9073",
            crossReferences: ["champ": "AF7985", "performax": "PA-461", "purolator": "A35440", "wix": "42412"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER CROSSFIRE '08-'04, MERCEDES SLK320 '04-",
            framPartNumber: "CA9689",
            crossReferences: ["champ": "AF7997", "performax": "PA-466", "purolator": "A45443", "wix": "42822"]
        ),
        ACCAirFilterEntry(
            application: "LEXUS GS V8 '09-'01, GS450H '09-'07, SC430 '09-'02",
            framPartNumber: "CA9379",
            crossReferences: ["champ": "AF7992", "performax": "PA-446", "purolator": "A35449", "wix": "46493"]
        ),
        ACCAirFilterEntry(
            application: "ACURA CL '03-'01, TL '03-'02",
            framPartNumber: "CA9502",
            crossReferences: ["champ": "AF7977", "performax": "PA-441", "purolator": "A25451", "wix": "42023"]
        ),
        ACCAirFilterEntry(
            application: "ACURA RSX '06-'02, CSX '06, HONDA CRV '06-'02",
            framPartNumber: "CA9493",
            crossReferences: ["champ": "AF9098", "performax": "PA-442", "purolator": "A25456", "wix": "42188"]
        ),
        ACCAirFilterEntry(
            application: "AUDI A4 '09-'02",
            framPartNumber: "CA9409",
            crossReferences: ["champ": "AF3593", "performax": "PA-472", "purolator": "A45457", "wix": "42972"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA COROLLA, MATRIX '09-'03 (VIBE, TC)",
            framPartNumber: "CA9482",
            crossReferences: ["champ": "AF3595", "performax": "PA-433", "purolator": "A25463", "wix": "46834"]
        ),
        ACCAirFilterEntry(
            application: "MERCEDES SLR MCLAREN '09-'05, C, CLK, ML '06-'98",
            framPartNumber: "CA8767",
            crossReferences: ["champ": "AF7971", "performax": "PA-422", "purolator": "A35470", "wix": "42525"]
        ),
        ACCAirFilterEntry(
            application: "JEEP GRAND CHEROKEE 4.7L H.O. '04-'02",
            framPartNumber: "CA9471",
            crossReferences: ["champ": "AF2548", "performax": "PA-431", "purolator": "A45488", "wix": "42190"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI AERIO 2.0L '02",
            framPartNumber: "CA9588",
            crossReferences: ["champ": "AF5099", "performax": "PA-435", "purolator": "A25496", "wix": "42182"]
        ),
        ACCAirFilterEntry(
            application: "CADILLAC CTS '07-'03",
            framPartNumber: "CA9459",
            crossReferences: ["champ": "AF9546", "performax": "PA-448", "purolator": "A45497", "wix": "46653"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ODYSSEY '04-'99",
            framPartNumber: "CA9481",
            crossReferences: ["champ": "AF7958", "performax": "PA-432", "purolator": "A25499", "wix": "46803"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD 2.4L '07-'03 (TSX '08-'07)",
            framPartNumber: "CA9564",
            crossReferences: ["champ": "AF3216", "performax": "PA-450", "purolator": "A25503", "wix": "46831"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD V6 '05-'03",
            framPartNumber: "CA9600",
            crossReferences: ["champ": "AF3245", "performax": "PA-451", "purolator": "A25507", "wix": "46832"]
        ),
        ACCAirFilterEntry(
            application: "DODGE RAM P/U 5.9L TD '09-'03, RAM 1500 8.3L '06-'04",
            framPartNumber: "CA9589",
            crossReferences: ["champ": "AF5986", "performax": "PA-454", "purolator": "A45512", "wix": "42846"]
        ),
        ACCAirFilterEntry(
            application: "SATURN ION 2.2L '05-'03, 2.4L '06, RED LINE 2.0L '05-'03",
            framPartNumber: "CA9603",
            crossReferences: ["champ": "AF2340", "performax": "PA-453", "purolator": "A35513", "wix": "46887"]
        ),
        ACCAirFilterEntry(
            application: "KIA SORENTO '09-'03",
            framPartNumber: "CA9525",
            crossReferences: ["champ": "AF2441", "performax": "PA-452", "purolator": "A35517", "wix": "42164"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER PACIFICA '08-'04",
            framPartNumber: "CA9662",
            crossReferences: ["champ": "AF5191", "performax": "PA-457", "purolator": "A55521", "wix": "46879"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA 6 V6 '11-'03 (CX-7)",
            framPartNumber: "CA9669",
            crossReferences: ["champ": "AF3895", "performax": "PA-460", "purolator": "A25525", "wix": "42885"]
        ),
        ACCAirFilterEntry(
            application: "FORD F-SERIES 5.4L '08-'05, EXPEDITION '06-'05",
            framPartNumber: "CA9687",
            crossReferences: ["champ": "AF1754", "performax": "PA-462", "purolator": "A35528", "wix": "46804"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI GALANT 2.4L & 3.8L, ENDEAVOR 3.8L '11-04, ECLIPSE '12-'06",
            framPartNumber: "CA9681",
            crossReferences: ["champ": "AF3958", "performax": "PA-459", "purolator": "A35534", "wix": "46873"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC HYBRID '05-'03",
            framPartNumber: "CA9565",
            crossReferences: ["champ": "AF3957", "performax": "PA-467", "purolator": "A25538", "wix": "49051"]
        ),
        ACCAirFilterEntry(
            application: "VW TOUAREG '15-'04, PORSCHE CAYENNE '18-'03, CAYMAN '12-07; AUDI Q7 '15-'07",
            framPartNumber: "CA10236",
            crossReferences: ["champ": "AF3933", "purolator": "A35546", "wix": "42859"]
        ),
        ACCAirFilterEntry(
            application: "PONTIAC GTO '06-'04",
            framPartNumber: "CA10538",
            crossReferences: ["champ": "AF3976", "purolator": "A35552", "wix": "46913"]
        ),
        ACCAirFilterEntry(
            application: "DODGE DURANGO V6 '09-'04, LEXUS RX450H '15-'10, TOYOTA HIGHLANDER HYBRID 3.5L '15-'11",
            framPartNumber: "CA9762",
            crossReferences: ["champ": "AF3956", "performax": "PA-468", "purolator": "A35553", "wix": "42750"]
        ),
        ACCAirFilterEntry(
            application: "MINI COOPER/CLUBMAN S '12-'02",
            framPartNumber: "CA9806",
            crossReferences: ["champ": "AF3906", "performax": "PA-464", "purolator": "A25554", "wix": "42800"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI VERONA '06-'04",
            framPartNumber: "CA10255",
            crossReferences: ["champ": "AF3963", "purolator": "A45555", "wix": "42838"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET COLORADO '07-'04",
            framPartNumber: "CA9778",
            crossReferences: ["champ": "AF1624", "performax": "PA-469", "purolator": "A35556", "wix": "42013"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA RX-8 '11-'04; DODGE VIPER '10-'08",
            framPartNumber: "CA9912",
            crossReferences: ["champ": "AF3961", "performax": "PA-471", "purolator": "A45557", "wix": "46835"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER 300 '10-'05 (MAGNUM, CHARGER)",
            framPartNumber: "CA9838",
            crossReferences: ["champ": "AF3904", "performax": "PA-475", "purolator": "A35560", "wix": "42843"]
        ),
        ACCAirFilterEntry(
            application: "FORD FIVE HUNDRED '07-'05 (FREESTYLE, MONTEGO)",
            framPartNumber: "CA9944",
            crossReferences: ["champ": "AF2771", "performax": "PA-474", "purolator": "A25566", "wix": "46924"]
        ),
        ACCAirFilterEntry(
            application: "FORD ESCAPE HYBRID '12-'05; MERCURY MILAN HYBRID '10",
            framPartNumber: "CA10170",
            crossReferences: ["champ": "AF3601", "performax": "PA-502", "purolator": "A25567", "wix": "49187"]
        ),
        ACCAirFilterEntry(
            application: "FORD MUSTANG 4.0L & 4.6L '10-'05",
            framPartNumber: "CA9895",
            crossReferences: ["champ": "AF3598", "performax": "PA-473", "purolator": "A45568", "wix": "46975"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TACOMA 4.0L '15-'05 (TUNDRA, FJ CRUISER)",
            framPartNumber: "CA9683",
            crossReferences: ["champ": "AF3959", "performax": "PA-458", "purolator": "A35578", "wix": "46888"]
        ),
        ACCAirFilterEntry(
            application: "FORD FUSION (MILAN) 4CYL '12-'06, MAZDA 6 2.5L '12-'09",
            framPartNumber: "CA10094",
            crossReferences: ["champ": "AF2785", "performax": "PA-479", "purolator": "A25582", "wix": "49114"]
        ),
        ACCAirFilterEntry(
            application: "FORD FUSION (MILAN) 3.0L '12-'06; LINCOLN ZEPHYR '06",
            framPartNumber: "CA10092",
            crossReferences: ["champ": "AF2786", "performax": "PA-480", "purolator": "A35583", "wix": "49053"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI TUCSON & KIA SPORTAGE '09-'05",
            framPartNumber: "CA10086",
            crossReferences: ["champ": "AF3993", "performax": "PA-488", "purolator": "A25584", "wix": "42834"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET AVEO '11-'05; PONTIAC G3 '10-'09, WAVE '08-'05; SUZUKI SWIFT+ '09-'04",
            framPartNumber: "CA9902",
            crossReferences: ["champ": "AF3975", "performax": "PA-484", "purolator": "A25588", "wix": "42831"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SANTA FE 3.5L '06-'03",
            framPartNumber: "CA9798",
            crossReferences: ["champ": "AF3960", "performax": "PA-482", "purolator": "A35589", "wix": "42879"]
        ),
        ACCAirFilterEntry(
            application: "SUBARU LEGACY, WRX, OUTBACK & TRIBECA '18-'04, IMPREZA & FORESTER '18-'09",
            framPartNumber: "CA9997",
            crossReferences: ["champ": "AF3984", "performax": "PA-487", "purolator": "A35592", "wix": "46914"]
        ),
        ACCAirFilterEntry(
            application: "PONTIAC G6 '10-'05; CHEVROLET MALIBU '08-'06",
            framPartNumber: "CA9948",
            crossReferences: ["champ": "AF1129", "performax": "PA-476", "purolator": "A25594", "wix": "46917"]
        ),
        ACCAirFilterEntry(
            application: "VW JETTA, GOLF, RABBIT 2.5L '12-'05; BEETLE '12",
            framPartNumber: "CA10085",
            crossReferences: ["champ": "AF3999", "performax": "PA-539", "purolator": "A25596", "wix": "49186"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SONATA 2.4L '10-'06",
            framPartNumber: "CA10083",
            crossReferences: ["champ": "AF4001", "performax": "PA-513", "purolator": "A35601", "wix": "49156"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SONATA 3.3L & AZERA '09-'06",
            framPartNumber: "CA10084",
            crossReferences: ["champ": "AF4000", "performax": "PA-514", "purolator": "A35602", "wix": "49052"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET IMPALA '11-'06, MONTE CARLO '07-'06, GRAND PRIX 5.3L '08-'05",
            framPartNumber: "CA10014",
            crossReferences: ["champ": "AF2962", "performax": "PA-478", "purolator": "A35603", "wix": "49115"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET HHR '11-'06",
            framPartNumber: "CA10093",
            crossReferences: ["champ": "AF3054", "performax": "PA-499", "purolator": "A15604", "wix": "49064"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TACOMA 4CYL '19-'05",
            framPartNumber: "CA10163",
            crossReferences: ["champ": "AF3994", "performax": "PA-483", "purolator": "A35625", "wix": "49155"]
        ),
        ACCAirFilterEntry(
            application: "FORD EXPLORER SPORT TRAC 4.6L '10-'06",
            framPartNumber: "CA10173",
            crossReferences: ["champ": "AF2780", "performax": "PA-515", "purolator": "A35633", "wix": "49145"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER PT CRUISER '10-'06",
            framPartNumber: "CA10192",
            crossReferences: ["champ": "AF4011", "performax": "PA-504", "purolator": "A25634", "wix": "49067"]
        ),
        ACCAirFilterEntry(
            application: "DODGE CALIBER '11-'07 (COMPASS, PATRIOT)",
            framPartNumber: "CA10118",
            crossReferences: ["champ": "AF4012", "performax": "PA-505", "purolator": "A25635", "wix": "49192"]
        ),
        ACCAirFilterEntry(
            application: "FORD F-SERIES '19-'08, EXPEDITION '19-'07",
            framPartNumber: "CA10262",
            crossReferences: ["champ": "AF2883", "performax": "PA-517", "purolator": "A35642", "super tech": "1330", "wix": "49883"]
        ),
        ACCAirFilterEntry(
            application: "KIA RIO/RIO5, HYUNDAI ACCENT '11-'06",
            framPartNumber: "CA10088",
            crossReferences: ["champ": "AF4003", "performax": "PA-506", "purolator": "A25647", "wix": "49069"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA CAMRY NON-HYBRID 4CYL '17-'07, VENZA 4CYL",
            framPartNumber: "CA10171",
            crossReferences: ["champ": "AF4017", "performax": "PA-518", "purolator": "A35649", "wix": "49223"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA 2.4L, 2.5L, 3.5L '13-'05; LEXUS ES350 '12-'07",
            framPartNumber: "CA10169",
            crossReferences: ["champ": "AF3996", "performax": "PA-485", "purolator": "A45650", "super tech": "3270", "wix": "49172"]
        ),
        ACCAirFilterEntry(
            application: "HONDA PILOT '13-'09; ODYSSEY 3.5L '10-'05; ACURA MDX 3.7L '09-'07",
            framPartNumber: "CA10013",
            crossReferences: ["champ": "AF3992", "performax": "PA-481", "purolator": "A25651", "wix": "42844"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC HYBRID '11-'06",
            framPartNumber: "CA10490",
            crossReferences: ["champ": "AF4020", "performax": "PA-559", "purolator": "A25652", "wix": "49157"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC '11-'06",
            framPartNumber: "CA10165",
            crossReferences: ["champ": "AF4008", "performax": "PA-507", "purolator": "A25653", "wix": "49065"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA COROLLA '19-'09 (MATRIX, VIBE), YARIS '18-'06",
            framPartNumber: "CA10190",
            crossReferences: ["champ": "AF4015", "performax": "PA-508", "purolator": "A25655", "wix": "49104"]
        ),
        ACCAirFilterEntry(
            application: "HONDA RIDGELINE '12-'06",
            framPartNumber: "CA10015",
            crossReferences: ["champ": "AF4002", "performax": "PA-509", "purolator": "A25656", "wix": "49119"]
        ),
        ACCAirFilterEntry(
            application: "HONDA FIT '08-'07",
            framPartNumber: "CA10233",
            crossReferences: ["champ": "AF4019", "performax": "PA-546", "purolator": "A25657", "wix": "49086"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN VERSA '12-'07, CUBE '12-'09, NV200 '19-'18",
            framPartNumber: "CA10234",
            crossReferences: ["champ": "AF4023", "performax": "PA-500", "purolator": "A15669", "wix": "49225"]
        ),
        ACCAirFilterEntry(
            application: "DODGE NITRO '11-'07, LIBERTY '12-'08",
            framPartNumber: "CA10228",
            crossReferences: ["champ": "AF4026", "performax": "PA-519", "purolator": "A35670", "wix": "49933"]
        ),
        ACCAirFilterEntry(
            application: "KIA OPTIMA VIN 3 & 4 '09-'06, RONDO '12-'07",
            framPartNumber: "CA10191",
            crossReferences: ["champ": "AF4022", "performax": "PA-520", "purolator": "A35671", "wix": "49175"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER SEBRING (200, AVENGER) '12-'07",
            framPartNumber: "CA9054",
            crossReferences: ["champ": "AF7984", "performax": "PA-521", "purolator": "A35672", "super tech": "1015", "wix": "42389"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI ENTOURAGE '09-'07; KIA SEDONA '12-'06",
            framPartNumber: "CA10271",
            crossReferences: ["champ": "AF4014", "performax": "PA-525", "purolator": "A45673", "wix": "49113"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA PRIUS '09-'04",
            framPartNumber: "CA10159",
            crossReferences: ["champ": "AF3983", "performax": "PA-510", "purolator": "A25698", "wix": "49116"]
        ),
        ACCAirFilterEntry(
            application: "FORD/LINCOLN/MAZDA/MERCURY V6 '19-'07; EXPLORER",
            framPartNumber: "CA10242",
            crossReferences: ["champ": "AF2884", "performax": "PA-511", "purolator": "A25699", "wix": "46935"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN FRONTIER 2.5L '19-'05 (EQUATOR)",
            framPartNumber: "CA10254",
            crossReferences: ["champ": "AF3997", "performax": "PA-566", "purolator": "A35700", "wix": "46916"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN SENTRA '12-'07",
            framPartNumber: "CA10346",
            crossReferences: ["champ": "AF4029", "performax": "PA-526", "purolator": "A45701", "wix": "49000"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN ALTIMA 2.5L '12-'07",
            framPartNumber: "CA10349",
            crossReferences: ["champ": "AF4030", "performax": "PA-501", "purolator": "A15703", "wix": "49057"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET COBALT 2.2L & 2.4L '01-'05 (G5 '09-'07)",
            framPartNumber: "CA9969",
            crossReferences: ["champ": "AF2956", "performax": "PA-522", "purolator": "A35707", "wix": "49117"]
        ),
        ACCAirFilterEntry(
            application: "FORD FOCUS '11-'08",
            framPartNumber: "CA10488",
            crossReferences: ["champ": "AF1890", "performax": "PA-535", "purolator": "A35775", "wix": "49890"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI ELANTRA 2.0L '12-'07, FORTE '12-'10",
            framPartNumber: "CA10470",
            crossReferences: ["champ": "AF4033", "performax": "PA-548", "purolator": "A35779", "super tech": "2020", "wix": "49070"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CRV '09-07",
            framPartNumber: "CA10344",
            crossReferences: ["champ": "AF4027", "performax": "PA-532", "purolator": "A45780", "wix": "49058"]
        ),
        ACCAirFilterEntry(
            application: "ACURA MDX, ZDX 3.7L '13-'10",
            framPartNumber: "CA11010",
            crossReferences: ["champ": "AF5186", "purolator": "A26172", "wix": "49610"]
        ),
        ACCAirFilterEntry(
            application: "SATURN ION '07-'06",
            framPartNumber: "CA9875",
            crossReferences: ["champ": "AF4007", "performax": "PA-529", "purolator": "A35783", "wix": "49054"]
        ),
        ACCAirFilterEntry(
            application: "ACURA TL '08-'07",
            framPartNumber: "CA10551",
            crossReferences: ["champ": "AF4043", "performax": "PA-531", "purolator": "A25787", "wix": "49224"]
        ),
        ACCAirFilterEntry(
            application: "MITSUBISHI LANCER '17-'08, OUTLANDER 3.0L '12-'07 & 2.4L '12-'11",
            framPartNumber: "CA10497",
            crossReferences: ["champ": "AF4034", "performax": "PA-560", "purolator": "A35789", "wix": "49023"]
        ),
        ACCAirFilterEntry(
            application: "KIA AMANTI '09-'07",
            framPartNumber: "CA10721",
            crossReferences: ["champ": "AF4037", "purolator": "A35791", "wix": "49900"]
        ),
        ACCAirFilterEntry(
            application: "INFINITI M35 '08-'06",
            framPartNumber: "CA10542",
            crossReferences: ["champ": "AF4010", "performax": "PA-562", "purolator": "A25792", "wix": "49001"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA MX-5 MIATA '12-'06",
            framPartNumber: "CA10495",
            crossReferences: ["champ": "AF4006", "performax": "PA-564", "purolator": "A25793", "wix": "42863"]
        ),
        ACCAirFilterEntry(
            application: "BMW 1-, 3-SERIES '12-'06",
            framPartNumber: "CA10464",
            crossReferences: ["champ": "AF3935", "performax": "PA-537", "purolator": "A45796", "wix": "49056"]
        ),
        ACCAirFilterEntry(
            application: "LEXUS GS350 '11-'07, GS430 '07-'06, IS250/IS350 '12-'06",
            framPartNumber: "CA10347",
            crossReferences: ["champ": "AF3998", "performax": "PA-534", "purolator": "A35798", "wix": "49146"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA TUNDRA 4.7L & 5.7L '18-'07",
            framPartNumber: "CA10343",
            crossReferences: ["champ": "AF4031", "performax": "PA-533", "purolator": "A55799", "wix": "49010"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA HIGHLANDER HYBRID '10-'06 (RX400H)",
            framPartNumber: "CA10257",
            crossReferences: ["champ": "AF4004", "performax": "PA-544", "purolator": "A25804", "wix": "49185"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI VERACRUZ '12-'07",
            framPartNumber: "CA10540",
            crossReferences: ["champ": "AF4035", "purolator": "A35816", "wix": "49059"]
        ),
        ACCAirFilterEntry(
            application: "JEEP WRANGLER '18-'07",
            framPartNumber: "CA10348",
            crossReferences: ["champ": "AF4025", "performax": "PA-553", "purolator": "A35819", "wix": "49018"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CAPTIVA SPORT '12; SATURN VUE '10-'08",
            framPartNumber: "CA10115",
            crossReferences: ["champ": "AF4042", "performax": "PA-550", "purolator": "A35820", "wix": "49102"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET COLORADO '12-'08",
            framPartNumber: "CA10466",
            crossReferences: ["champ": "AF3095", "performax": "PA-549", "purolator": "A55822", "wix": "49429"]
        ),
        ACCAirFilterEntry(
            application: "NISSAN Z '19-'07 (INFINITI G25, G35, G37, EX35)",
            framPartNumber: "CA10544",
            crossReferences: ["champ": "AF4038", "performax": "PA-543", "purolator": "A35824", "wix": "49362"]
        ),
        ACCAirFilterEntry(
            application: "AUDI A3 2.0L '09-'06 (EOS, JETTA, PASSAT), TT '09-'08",
            framPartNumber: "CA10256",
            crossReferences: ["champ": "AF3897", "performax": "PA-530", "purolator": "A35826", "wix": "49843"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SANTA FE '09-'07",
            framPartNumber: "CA10539",
            crossReferences: ["champ": "AF4021", "performax": "PA-542", "purolator": "A25833", "wix": "49191"]
        ),
        ACCAirFilterEntry(
            application: "FORD ESCAPE V6 '12-'09 (TRIBUTE, MARINER)",
            framPartNumber: "CA10616",
            crossReferences: ["champ": "AF2893", "performax": "PA-575", "purolator": "A25841", "wix": "49893"]
        ),
        ACCAirFilterEntry(
            application: "CADILLAC CTS '14-'08",
            framPartNumber: "CA10626",
            crossReferences: ["champ": "AF3096", "performax": "PA-557", "purolator": "A35880", "wix": "49498"]
        ),
        ACCAirFilterEntry(
            application: "FORD MUSTANG '14-'10",
            framPartNumber: "CA10781",
            crossReferences: ["champ": "AF4897", "performax": "PA-589", "purolator": "A35907", "wix": "49201"]
        ),
        ACCAirFilterEntry(
            application: "HONDA FIT '14-'09",
            framPartNumber: "CA10650",
            crossReferences: ["champ": "AF4055", "performax": "PA-567", "purolator": "A26052", "wix": "49460"]
        ),
        ACCAirFilterEntry(
            application: "KIA BORREGO '11-'09",
            framPartNumber: "CA10680",
            crossReferences: ["champ": "AF4054", "purolator": "A36054", "wix": "49600"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI GENESIS 3.8L V6 '11-'09",
            framPartNumber: "CA10656",
            crossReferences: ["champ": "AF4052", "purolator": "A36055", "wix": "49100"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI GENESIS 4.6L V8 '12-'09, 5.0L '12, EQUUS '12-'11",
            framPartNumber: "CA10661",
            crossReferences: ["champ": "AF4057", "purolator": "A46056", "wix": "49004"]
        ),
        ACCAirFilterEntry(
            application: "DODGE CALIBER 2.4L TURBO '09-'08",
            framPartNumber: "CA10065",
            crossReferences: ["champ": "AF4056", "purolator": "A26057", "wix": "49432"]
        ),
        ACCAirFilterEntry(
            application: "ACURA TSX 2.4L '12-'09",
            framPartNumber: "CA10802",
            crossReferences: ["champ": "AF4051", "performax": "PA-565", "purolator": "A36061", "wix": "49200"]
        ),
        ACCAirFilterEntry(
            application: "FORD EXPLORER '98-'96",
            framPartNumber: "CA8141",
            crossReferences: ["champ": "AF1641", "performax": "PA-210", "purolator": "A26067", "wix": "46419"]
        ),
        ACCAirFilterEntry(
            application: "AUDI A4, A5, Q5 2.0L '17-'08",
            framPartNumber: "CA10522",
            crossReferences: ["champ": "AF3605", "purolator": "A16093", "wix": "49043"]
        ),
        ACCAirFilterEntry(
            application: "KIA SOUL 1.6L & 2.0L '11-'10",
            framPartNumber: "CA10699",
            crossReferences: ["champ": "AF4062", "performax": "PA-568", "purolator": "A16094", "wix": "49400"]
        ),
        ACCAirFilterEntry(
            application: "HONDA INSIGHT '13-'10",
            framPartNumber: "CA10720",
            crossReferences: ["champ": "AF4063", "purolator": "A26100", "wix": "49270"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI GRAND VITARA '12-'09",
            framPartNumber: "CA10839",
            crossReferences: ["champ": "AF4058", "purolator": "A36101", "wix": "49800"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CAMARO '12-'10, CAPRICE PPV",
            framPartNumber: "CA10690",
            crossReferences: ["champ": "AF3173", "performax": "PA-580", "purolator": "A36102", "wix": "49475"]
        ),
        ACCAirFilterEntry(
            application: "LEXUS GS460 '11-'08, GS350 '18",
            framPartNumber: "CA10996",
            crossReferences: ["champ": "AF4068", "purolator": "A36103", "wix": "49240"]
        ),
        ACCAirFilterEntry(
            application: "FORD SUPERDUTY 6.7L DIESEL '16-'11",
            framPartNumber: "CA10888",
            crossReferences: ["champ": "LAF6902", "performax": "PA-552", "purolator": "A36109", "wix": "49902"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA PRIUS '17-'10; LEXUS CT200h '13-'11, NX300h '18",
            framPartNumber: "CA10741",
            crossReferences: ["champ": "AF4065", "performax": "PA-563", "purolator": "A26114", "wix": "49320"]
        ),
        ACCAirFilterEntry(
            application: "JEEP GRAND CHEROKEE, TOYOTA SIENNA '19-'11; LEXUS RX350 '18-'10",
            framPartNumber: "CA10755",
            crossReferences: ["champ": "AF5190", "performax": "PA-578", "purolator": "A36116", "super tech": "3310", "wix": "49430"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI TUCSON '15-'10; KIA SPORTAGE 2.4L '17-'11",
            framPartNumber: "CA10889",
            crossReferences: ["champ": "AF5187", "performax": "PA-579", "purolator": "A26118", "wix": "49210"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CR-V 2.4L '12-'10",
            framPartNumber: "CA10885",
            crossReferences: ["champ": "AF4067", "performax": "PA-576", "purolator": "A26119", "wix": "49230"]
        ),
        ACCAirFilterEntry(
            application: "FORD TRANSIT CONNECT '13-'10",
            framPartNumber: "CA10834",
            crossReferences: ["champ": "AF6900", "performax": "PA-570", "purolator": "A36120", "wix": "49901"]
        ),
        ACCAirFilterEntry(
            application: "TOYOTA 4RUNNER, FJ CRUISER 4.0L '19-'10; LEXUS GX460 '19-'10",
            framPartNumber: "CA10835",
            crossReferences: ["champ": "AF4066", "performax": "PA-576", "purolator": "A36122", "wix": "49350"]
        ),
        ACCAirFilterEntry(
            application: "SUZUKI KIZASHI '12-'10",
            framPartNumber: "CA10998",
            crossReferences: ["champ": "AF5184", "purolator": "A36123", "wix": "49008"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI SONATA '15-'11, SANTA FE '12-'10; KIA SORENTO, OPTIMA '13-'11",
            framPartNumber: "CA10881",
            crossReferences: ["champ": "AF5185", "performax": "PA-571", "purolator": "A36124", "wix": "49250"]
        ),
        ACCAirFilterEntry(
            application: "BUICK LACROSSE '12-'10, REGAL '17-'11, ALLURE '10, SAAB 9-5 2.0T '11",
            framPartNumber: "CA10685",
            crossReferences: ["champ": "AF3128", "performax": "PA-586", "purolator": "A46130", "wix": "49421"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET EQUINOX (GMC TERRAIN) '17-'10",
            framPartNumber: "CA10465",
            crossReferences: ["champ": "AF3138", "performax": "PA-569", "purolator": "A36131", "super tech": "1510", "wix": "49727"]
        ),
        ACCAirFilterEntry(
            application: "FORD FIESTA '19-'11",
            framPartNumber: "CA10997",
            crossReferences: ["champ": "AF4904", "performax": "PA-582", "purolator": "A26140", "wix": "49604"]
        ),
        ACCAirFilterEntry(
            application: "BMW 528i & Z4 2.0L N20 '12, 3.0L N52 '11-'10",
            framPartNumber: "CA10994",
            crossReferences: ["champ": "AF3927", "purolator": "A46143", "wix": "49208"]
        ),
        ACCAirFilterEntry(
            application: "CADILLAC SRX '12-'10",
            framPartNumber: "CA10867",
            crossReferences: ["champ": "AF3139", "purolator": "A46145", "wix": "49158"]
        ),
        ACCAirFilterEntry(
            application: "GM HD TRUCKS 6.6L DIESEL '16-'11",
            framPartNumber: "CA11033",
            crossReferences: ["champ": "LAF3141", "performax": "PA-592", "purolator": "A36146", "wix": "49314"]
        ),
        ACCAirFilterEntry(
            application: "FORD FOCUS '19-'12",
            framPartNumber: "CA11114",
            crossReferences: ["champ": "AF6908", "performax": "PA-584", "purolator": "A36149", "wix": "49017"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CR-Z '12-'11",
            framPartNumber: "CA11041",
            crossReferences: ["champ": "AF5195", "purolator": "A26150", "wix": "49390"]
        ),
        ACCAirFilterEntry(
            application: "DODGE JOURNEY, AVENGER (CHRYSLER 200) 3.6L '18-'11",
            framPartNumber: "CA11170",
            crossReferences: ["champ": "AF5205", "performax": "PA-581", "purolator": "A36151", "super tech": "1000", "wix": "49049"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CRUZE 1.4T '17-'11; BUICK VERANO 2.4L '12; BUICK CASCADA 1.6L '18",
            framPartNumber: "CA10989",
            crossReferences: ["champ": "AF3139", "performax": "PA-593", "purolator": "A46152", "wix": "49739"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ODYSSEY 3.5L '13-'11",
            framPartNumber: "CA11042",
            crossReferences: ["champ": "AF5196", "performax": "PA-588", "purolator": "A26153", "wix": "49009"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET CRUZE 1.8L '16-'11, BUICK VERANO 2.0L TURBO '14-'13",
            framPartNumber: "CA10990",
            crossReferences: ["champ": "AF3145", "performax": "PA-583", "purolator": "A36163", "wix": "49730"]
        ),
        ACCAirFilterEntry(
            application: "CHRYSLER 300 '19-'11; DODGE CHARGER/CHALLENGER '19-",
            framPartNumber: "CA11052",
            crossReferences: ["champ": "AF5197", "performax": "PA-591", "purolator": "A36167", "wix": "49746"]
        ),
        ACCAirFilterEntry(
            application: "JEEP PATRIOT/COMPASS, DODGE CALIBER '17-'11",
            framPartNumber: "CA11048",
            crossReferences: ["champ": "AF3612", "performax": "PA-587", "purolator": "A16168", "wix": "49014"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET VOLT '13-'11",
            framPartNumber: "CA11049",
            crossReferences: ["champ": "AF3148", "purolator": "A26169", "wix": "49244"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC 1.8L '15-'12, ACURA ILX '15",
            framPartNumber: "CA11113",
            crossReferences: ["champ": "AF5201", "performax": "PA-590", "purolator": "A26171", "wix": "49031"]
        ),
        ACCAirFilterEntry(
            application: "FIAT 500 1.4L NON-TURBO '16-'12",
            framPartNumber: "CA11109",
            crossReferences: ["champ": "AF5199", "purolator": "A16183", "wix": "49048"]
        ),
        ACCAirFilterEntry(
            application: "FIAT 500 ABARTH TURBO '17-'12",
            framPartNumber: "CA11250",
            crossReferences: ["champ": "AF5200", "purolator": "A16184", "wix": "WA10006"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC HYBRID '13-'12",
            framPartNumber: "CA11256",
            crossReferences: ["champ": "AF5203", "purolator": "A26196", "wix": "49091"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC SI '12, ACURA ILX '15",
            framPartNumber: "CA11121",
            crossReferences: ["champ": "AF5208", "performax": "PA-594", "purolator": "A26197", "wix": "49530"]
        ),
        ACCAirFilterEntry(
            application: "SCION IQ '13-'12",
            framPartNumber: "CA10762",
            crossReferences: ["champ": "AF5204", "purolator": "A16198", "wix": "49740"]
        ),
        ACCAirFilterEntry(
            application: "FORD ESCAPE 2.5L '19-'13",
            framPartNumber: "CA11456",
            crossReferences: ["champ": "AF6910", "performax": "PA-595", "purolator": "A26199", "wix": "WA10095"]
        ),
        ACCAirFilterEntry(
            application: "HYUNDAI ACCENT/VELOSTER, KIA SOUL/RIO/RIO5 '17-'12",
            framPartNumber: "CA11206",
            crossReferences: ["champ": "AF5206", "performax": "PA-597", "purolator": "A16200", "wix": "49022"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET IMPALA '13-'12, IMPALA LIMITED '14",
            framPartNumber: "CA11227",
            crossReferences: ["champ": "AF3171", "performax": "PA-596", "purolator": "A26201", "wix": "49288"]
        ),
        ACCAirFilterEntry(
            application: "FORD C-MAX, FUSION HYBRID '19-'13",
            framPartNumber: "CA11482",
            crossReferences: ["champ": "AF9911", "purolator": "A36271", "wix": "WA10036"]
        ),
        ACCAirFilterEntry(
            application: "FORD FUSION NON-HYBRID '19-'13",
            framPartNumber: "CA11480",
            crossReferences: ["champ": "AF9912", "performax": "PA-602", "purolator": "A36272", "wix": "WA10048"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET SONIC '19-'12",
            framPartNumber: "CA11222",
            crossReferences: ["champ": "AF5209", "purolator": "A26273", "wix": "49590"]
        ),
        ACCAirFilterEntry(
            application: "MAZDA 3 SKYACTIV '13-'12, CX-5 '13, MAZDA 3 '18-'17",
            framPartNumber: "CA11259",
            crossReferences: ["champ": "AF5211", "performax": "PA-611", "purolator": "A26280", "wix": "49247"]
        ),
        ACCAirFilterEntry(
            application: "HONDA CIVIC SI '11-'06, ELEMENT '11-'07; ACURA CSX '11-",
            framPartNumber: "CA10359",
            crossReferences: ["champ": "AF3592", "performax": "PA-536", "purolator": "A26306", "wix": "49120"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD V6 '12-'08, ACURA TSX V6 '12-'10, TL '12-",
            framPartNumber: "CA10468",
            crossReferences: ["champ": "AF4045", "performax": "PA-545", "purolator": "A36308", "super tech": "1830", "wix": "49041"]
        ),
        ACCAirFilterEntry(
            application: "HONDA ACCORD 4CYL '12-'08, CROSSTOUR 4CYL '12",
            framPartNumber: "CA10467",
            crossReferences: ["champ": "AF4044", "performax": "PA-540", "purolator": "A36309", "wix": "49040"]
        ),
        ACCAirFilterEntry(
            application: "ACURA RDX '12-'07",
            framPartNumber: "CA10578",
            crossReferences: ["champ": "AF4028", "purolator": "A26312", "wix": "49123"]
        ),
        ACCAirFilterEntry(
            application: "GMC ACADIA '18-'07 (ENCLAVE, OUTLOOK, TRAVERSE)",
            framPartNumber: "CA10110",
            crossReferences: ["champ": "AF3083", "performax": "PA-541", "purolator": "A66313", "wix": "49634"]
        ),
        ACCAirFilterEntry(
            application: "MINI COOPER, COUNTRYMAN '12-'07",
            framPartNumber: "CA10693",
            crossReferences: ["champ": "AF3219", "purolator": "A16318", "wix": "49235"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET VANS '96-'67 (GMC)",
            framPartNumber: "CA192",
            crossReferences: ["champ": "AF178", "performax": "PA-19", "purolator": "A30067", "wix": "42088"]
        ),
        ACCAirFilterEntry(
            application: "DODGE COLT '88-'84 (MIRAGE)",
            framPartNumber: "CA133",
            crossReferences: ["champ": "AF133", "performax": "PA-141", "purolator": "A40068", "wix": "42061"]
        ),
        ACCAirFilterEntry(
            application: "SUBARU '94-'83, NISSAN '89-'75",
            framPartNumber: "CA4303",
            crossReferences: ["champ": "AF302", "performax": "PA-140", "purolator": "A20070", "wix": "42136"]
        ),
        ACCAirFilterEntry(
            application: "AUDI A4 '01-'96, A6 '05-'98, S4 '02-'00; BMW V8 '07-'93; VW PASSAT '05-'98",
            framPartNumber: "CA7651",
            crossReferences: ["champ": "AF7884", "performax": "PA-252", "purolator": "A47039", "wix": "42295"]
        ),
        ACCAirFilterEntry(
            application: "MERCEDES C-CLASS '97-'94",
            framPartNumber: "CA8095",
            crossReferences: ["champ": "AF7888", "performax": "PA-403", "purolator": "A37327", "wix": "46321"]
        ),
        ACCAirFilterEntry(
            application: "VOLVO S40 & V50 2.4L & 2.5L '11-'04, C30/C70 '12-'06",
            framPartNumber: "CA10253",
            crossReferences: ["champ": "AF3982", "purolator": "A37492", "wix": "46938"]
        ),
        ACCAirFilterEntry(
            application: "MERCEDES E-CLASS '02-'96",
            framPartNumber: "CA8071",
            crossReferences: ["champ": "AF7941", "performax": "PA-400", "purolator": "A27698", "wix": "42462"]
        ),
        ACCAirFilterEntry(
            application: "BMW 750IL '02-'96, X5 3.0L '07-'01",
            framPartNumber: "CA8220",
            crossReferences: ["champ": "AF7973", "performax": "PA-409", "purolator": "A27765", "wix": "49907"]
        ),
        ACCAirFilterEntry(
            application: "FORD MUSTANG 4CYL '86-'79; MERCURY CAPRI 2.3L '75",
            framPartNumber: "CA303",
            crossReferences: ["champ": "AF52", "performax": "PA-17", "purolator": "A40090", "wix": "42067"]
        ),
        ACCAirFilterEntry(
            application: "CHEVROLET VARIOUS V8 P/U, VANS, SUV '99-'68 (GMC)",
            framPartNumber: "CA326",
            crossReferences: ["champ": "AF348", "performax": "PA-11", "purolator": "A50091", "super tech": "1595", "wix": "42098"]
        ),
        ACCAirFilterEntry(
            application: "PONTIAC FIREBIRD '92-'77",
            framPartNumber: "CA327",
            crossReferences: ["champ": "AF329", "performax": "PA-15", "purolator": "A50092", "wix": "42101"]
        )
    ]
}
