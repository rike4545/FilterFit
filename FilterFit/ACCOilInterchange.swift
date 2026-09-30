import Foundation

// MARK: - ACCOilInterchange
//
// Oil filter interchange captured from the ACC Barcodes shop tool's
// cross-reference table (barcodes.alwaysunpredictable.com/crossref, guest
// access), retrieved 2026-09-30. Generated, not hand-written: every
// number below is transcribed verbatim from that table, so nothing here is
// derived or inferred.
//
// ACC keys each row by a FRAM "core" rather than by one OEM number, and lists
// every number a brand publishes against that core. Both shapes are kept as
// found: `oemNumbers` holds each OEM number the row covers, `parts` holds each
// brand's full list in ACC's own order.
//
// Several numbers against one core mean one of two things, and the difference
// decides whether a single answer can be given. FRAM PH3614/TG3614/XG3614 and
// Purolator L10241/PL10241/TL10241 share a digit stem: one filter in several
// product tiers, whose base is the tier the app's brand catalogs already derive
// from. WIX 51348/51762/57000 share no stem: different parts, and choosing
// between them would assert a fitment this table does not establish. So
// `basePartNumber` answers in the first case and declines in the second, while
// `partNumbers` always hands back the whole list.
//
// One OEM number can also appear against several cores (19 of the 121 here do),
// and then the number alone does not say which filter the vehicle takes. Those
// decline too — see matchingCores(forOEM:).
//
// This is one source. FilterInterchange.groups stays the curated core, held to
// a two-source bar, and wins on every OEM number it already covers; this table
// is consulted only for applications the curated set does not reach.

/// One ACC cross-reference row: the aftermarket equivalents of a FRAM core.
struct ACCInterchangeCore: Identifiable, Hashable {
    /// ACC's row key — the FRAM core number.
    let core: String
    /// Every OEM part number this row covers.
    let oemNumbers: [String]
    /// Lowercased brand key -> every part number ACC lists for that brand.
    let parts: [String: [String]]

    var id: String { core }
}

enum ACCOilInterchange {

    /// Every ACC row listing an OEM number. Usually one, but 19 of the 121
    /// OEM numbers in this table appear against two or three cores — Subaru
    /// 15208-AA100 is listed against both COR6607ACC (FRAM PH6607) and
    /// COR9688ACC (PH9688), which are different filters.
    static func matchingCores(forOEM oem: String?) -> [ACCInterchangeCore] {
        guard let oem else { return [] }
        let key = normalize(oem)
        return Self.cores.filter { $0.oemNumbers.contains { normalize($0) == key } }
    }

    /// The row covering an OEM number, but only when exactly one row claims
    /// it. Where several do, the number alone does not decide which filter the
    /// vehicle takes, so everything built on this declines rather than pick the
    /// first row and present a coin toss as an answer.
    static func core(forOEM oem: String?) -> ACCInterchangeCore? {
        let claiming = matchingCores(forOEM: oem)
        return claiming.count == 1 ? claiming.first : nil
    }

    /// Every number a brand publishes for an OEM application, matching brand
    /// names fuzzily the way the rest of the app does ("PurolatorONE™" ->
    /// purolator). Empty when the table does not cover the application.
    static func partNumbers(brand: String, oem: String?) -> [String] {
        guard let core = core(forOEM: oem) else { return [] }
        let brandKey = brand.lowercased()
        if let exact = core.parts[brandKey] { return exact }
        return core.parts.first { brandKey.contains($0.key) }?.value ?? []
    }

    /// Prefixes that mark a brand's base product line, so a listing carrying
    /// one is the tier the brand catalogs derive from.
    private static let baseLinePrefixes: [String: [String]] = [
        "fram": ["PH", "CH"],
        "purolator": ["L"],
        "k&n": ["HP-"]
    ]

    /// Suffixes a brand adds for an upmarket line, so a listing without one is
    /// the base. These mirror the lines the brand catalogs already model:
    /// STPLine.extendedLife, WIXLine.xp, PremiumGuardLine.extended.
    private static let upmarketLineSuffixes: [String: [String]] = [
        "stp": ["XL"],
        "wix": ["XP", "XE"],
        "premium guard": ["EX", "C"],
        "mobil": ["A"]
    ]

    /// The longest run of digits in a part number — its stem. Two listings with
    /// the same stem are tiers of one filter; different stems are different
    /// parts.
    static func digitStem(_ number: String) -> String {
        var longest = "", current = ""
        for character in number {
            if character.isNumber {
                current.append(character)
                if current.count > longest.count { longest = current }
            } else {
                current = ""
            }
        }
        return longest
    }

    /// The base number a brand publishes for an application, or nil when ACC's
    /// listings are different parts rather than tiers of one — see the note at
    /// the top of this file.
    static func basePartNumber(brand: String, oem: String?) -> String? {
        guard let core = core(forOEM: oem) else { return nil }
        let brandKey = brand.lowercased()
        guard let match = core.parts.first(where: { brandKey == $0.key })
            ?? core.parts.first(where: { brandKey.contains($0.key) })
        else { return nil }
        let numbers = match.value
        guard let only = numbers.first else { return nil }
        if numbers.count == 1 { return only }

        // Tiers of one filter share a digit stem; different stems are different
        // parts, and this declines rather than choose.
        let stem = digitStem(only)
        guard !stem.isEmpty, numbers.allSatisfy({ digitStem($0) == stem }) else { return nil }

        let prefixes = baseLinePrefixes[match.key] ?? []
        let suffixes = upmarketLineSuffixes[match.key] ?? []
        func isBase(_ number: String) -> Bool {
            let upper = number.uppercased()
            if !prefixes.isEmpty { return prefixes.contains { upper.hasPrefix($0) } }
            if !suffixes.isEmpty { return !suffixes.contains { upper.hasSuffix($0) } }
            return false
        }
        // Shortest then alphabetical keeps the answer stable for brands with no
        // line convention on file (ACDelco PF47 over PF47E/PF47F).
        return numbers.sorted {
            if isBase($0) != isBase($1) { return isBase($0) }
            if $0.count != $1.count { return $0.count < $1.count }
            return $0 < $1
        }.first
    }

    /// Every brand's listing for an OEM application except the caller's own
    /// brand, for showing a buyer what else fits.
    static func siblingParts(excludingBrand brand: String, oem: String?) -> [(brand: String, partNumbers: [String])] {
        guard let core = core(forOEM: oem) else { return [] }
        let brandKey = brand.lowercased()
        return core.parts
            .filter { !brandKey.contains($0.key) }
            .map { (brand: displayName(forKey: $0.key), partNumbers: $0.value) }
            .sorted { $0.brand.localizedCaseInsensitiveCompare($1.brand) == .orderedAscending }
    }

    private static func normalize(_ raw: String) -> String {
        raw.uppercased().unicodeScalars
            .filter { CharacterSet.alphanumerics.contains($0) }
            .map(String.init)
            .joined()
    }

    static func displayName(forKey key: String) -> String {
        switch key {
        case "acdelco":             return "ACDelco"
        case "carquest":            return "Carquest"
        case "denso":               return "Denso"
        case "ecogard":             return "EcoGard"
        case "fram":                return "FRAM"
        case "k&n":                 return "K&N"
        case "microgard":           return "MicroGard"
        case "mobil":               return "Mobil 1"
        case "motorcraft":          return "Motorcraft"
        case "napa":                return "NAPA"
        case "premium guard":       return "Premium Guard"
        case "purolator":           return "Purolator"
        case "service champ":       return "Service Champ"
        case "stp":                 return "STP"
        case "super tech":          return "Super Tech"
        case "super tech shop":     return "Super Tech (shop)"
        case "wix":                 return "WIX"
        default:              return key.capitalized
        }
    }

    // MARK: - Table

    static let cores: [ACCInterchangeCore] = [
        ACCInterchangeCore(
            core: "COR10060ACC",
            oemNumbers: ["16510-78J00", "16510-78J01", "FL-2056", "MO-339", "MO-769"],
            parts: [
                "acdelco": ["PF48", "PF48E", "PF64", "UPF48R"],
                "carquest": ["84060", "84073", "R84060"],
                "denso": ["150-2020"],
                "fram": ["PH10060", "TG10060", "XG10060", "FP10060", "HM10060"],
                "k&n": ["HP-1017", "PS-1017", "PS-1107", "PS-2011"],
                "microgard": ["MGL10060", "MGL57060"],
                "mobil": ["M1-113", "M1-113A"],
                "motorcraft": ["FL-2056"],
                "napa": ["7060", "7073", "27060", "37060", "47060"],
                "premium guard": ["PG2222"],
                "purolator": ["L12222", "PBL12222", "PL12222", "TL12222"],
                "service champ": ["OF2222"],
                "stp": ["S10060", "S10060XL"],
                "super tech": ["ST10060", "ST10086"],
                "super tech shop": ["B-10060"],
                "wix": ["57060", "57060XP", "57073", "WL7530"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR10158ACC",
            oemNumbers: ["04152-31060", "04152-31080", "04152-38010", "04152-YZZA2", "04152-YZZA3", "04152-YZZA5"],
            parts: [
                "acdelco": ["PF2260"],
                "carquest": ["84173"],
                "denso": ["150-3020"],
                "fram": ["CH10158", "CH10158ECO", "FP10158", "TG10158", "XG10158"],
                "k&n": ["HP-7023", "PS-7023"],
                "microgard": ["MGL10158", "MGL57173"],
                "mobil": ["M1C-256", "M1C-256A"],
                "napa": ["7173"],
                "premium guard": ["PG5609"],
                "purolator": ["L25609", "PBL25609", "PL25609", "TL25609"],
                "service champ": ["CF5609"],
                "stp": ["S10158", "S10158XL"],
                "super tech shop": ["B-10158"],
                "wix": ["57173"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR10295ACC",
            oemNumbers: ["04152-38020", "04152-51010", "04152-YZZA4"],
            parts: [
                "carquest": ["84041", "84292", "R84041"],
                "denso": ["150-3023"],
                "ecogard": ["X5702"],
                "fram": ["CH10295", "CH10295ECO", "FP10295", "TG10295", "XG10295"],
                "k&n": ["HP-7018", "PS-7018"],
                "microgard": ["MGL10295", "MGL57041"],
                "mobil": ["M1C-453", "M1C-453A"],
                "napa": ["7041", "47041"],
                "premium guard": ["PG1010C", "PG5702"],
                "purolator": ["L25702", "PBL25702", "PL25702", "TL25702"],
                "service champ": ["CF5702"],
                "stp": ["S10295", "S10295XL"],
                "super tech shop": ["B-10295"],
                "wix": ["57041", "57041XP", "57310", "WL7528"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR10358ACC",
            oemNumbers: ["04152-37010", "04152-B1010", "04152-YZZA6"],
            parts: [
                "acdelco": ["PF1768"],
                "carquest": ["84064", "R84064"],
                "denso": ["150-3024"],
                "fram": ["CH10358", "FP10358", "TG10358", "XG10358"],
                "k&n": ["HP-7021"],
                "microgard": ["MGL10358", "MGL57064"],
                "mobil": ["M1C-154", "M1C-154A"],
                "napa": ["7064", "27064", "37046", "47064"],
                "premium guard": ["PG6311"],
                "purolator": ["L16311", "PBL16311", "PL16311", "TL16311"],
                "service champ": ["CF6311"],
                "stp": ["S10358", "S10358XL"],
                "super tech shop": ["B-10358"],
                "wix": ["57064", "57064XP"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR10855ACC",
            oemNumbers: ["26320-3CAA0"],
            parts: [
                "carquest": ["84050", "R84050"],
                "fram": ["CH10855", "FP10855", "TG10855", "XG10855"],
                "k&n": ["PS-7030"],
                "microgard": ["MGA10082", "MGL10164", "MGL10855"],
                "napa": ["7050", "100032", "100082", "100164", "2100032", "2100082", "2100164"],
                "premium guard": ["PG6127"],
                "purolator": ["L26127", "PL26127", "TL26127"],
                "service champ": ["CF6127"],
                "stp": ["S10855", "S10855XL"],
                "super tech shop": ["B-10855"],
                "wix": ["57050", "WL10082", "WL10164", "WL7602"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR10890ACC",
            oemNumbers: ["FL-2051", "FL-2051S"],
            parts: [
                "acdelco": ["PF67"],
                "carquest": ["84151", "R84151"],
                "denso": ["150-2051"],
                "ecogard": ["X6128"],
                "fram": ["PH10890", "FP10890"],
                "k&n": ["HP-4005"],
                "microgard": ["MGL57151"],
                "mobil": ["M1-405", "M1-405A"],
                "motorcraft": ["FL-2051", "FL-2051S"],
                "napa": ["7151", "27151", "47151"],
                "premium guard": ["PG6128"],
                "purolator": ["L46128", "PBL46128", "PL46128", "TL46128"],
                "service champ": ["OF6128"],
                "stp": ["S10890", "S10890XL"],
                "super tech shop": ["B-10890"],
                "wix": ["57151", "57151XP"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR10955ACC",
            oemNumbers: ["MO-744"],
            parts: [
                "carquest": ["84144", "84526", "R84526"],
                "fram": ["CH10955", "FP10955", "XG10955"],
                "microgard": ["MGL10955", "MGL57526"],
                "mobil": ["M1C-455", "M1C-455A"],
                "napa": ["7144", "7526", "27526", "47526"],
                "premium guard": ["PG6135"],
                "purolator": ["L36135", "PL36135", "TL36135"],
                "service champ": ["CF6135"],
                "stp": ["S10955", "S10955XL"],
                "super tech": ["ST10955"],
                "super tech shop": ["B-10955"],
                "wix": ["57144", "57526", "57526XP"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR11473ACC",
            oemNumbers: ["15208-92C09", "15208-92C0N", "15208-HG00D"],
            parts: [
                "carquest": ["94715", "95515"],
                "fram": ["CH11473"],
                "purolator": ["L18182", "TL18182"],
                "service champ": ["CF8182"],
                "stp": ["S11473XL"],
                "super tech shop": ["B-11473"],
                "wix": ["WL7515"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR11665ACC",
            oemNumbers: ["MO-349"],
            parts: [
                "acdelco": ["PF600G"],
                "carquest": ["94010"],
                "fram": ["CH11665", "TG11665", "XG11665"],
                "k&n": ["HP-7026", "PS-7026"],
                "microgard": ["MGL10010"],
                "mobil": ["M1C-456A"],
                "napa": ["100010", "2100010", "4100010"],
                "premium guard": ["PG6296", "PG9925EX"],
                "purolator": ["L36296", "PBL36296", "PL36296", "TL36296"],
                "service champ": ["CF6296"],
                "stp": ["S11665", "S11665XL"],
                "super tech shop": ["B-11665"],
                "wix": ["WL10010", "WL10010XP"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR11934ACC",
            oemNumbers: ["263203CKB0"],
            parts: [
                "carquest": ["94719"],
                "fram": ["CH11934"],
                "napa": ["100033"],
                "purolator": ["L18179"],
                "service champ": ["CF8179"],
                "stp": ["S11934XL"],
                "super tech shop": ["B-11934"],
                "wix": ["WL10033"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR11955ACC",
            oemNumbers: ["FL-2062", "FL-2062A"],
            parts: [
                "carquest": ["94103"],
                "fram": ["CH11955", "TG11955"],
                "microgard": ["MGL10050"],
                "mobil": ["M1C-351A"],
                "motorcraft": ["FL-2062", "FL-2062A"],
                "napa": ["100050", "2100050"],
                "premium guard": ["PG8154"],
                "purolator": ["L38154", "TL38154"],
                "service champ": ["CF8154"],
                "stp": ["S11955", "S11955XL"],
                "super tech shop": ["B-11955"],
                "wix": ["WL10050"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR12782ACC",
            oemNumbers: ["26350-2M000"],
            parts: [
                "carquest": ["95325"],
                "fram": ["CH12782"],
                "microgard": ["MSL10473"],
                "napa": ["100473"],
                "premium guard": ["PG99518EX"],
                "purolator": ["PL11520", "TL11520"],
                "service champ": ["CF1520"],
                "stp": ["S45017"],
                "super tech shop": ["B-12782"],
                "wix": ["WL10473"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR12811ACC",
            oemNumbers: ["263502S000", "263502S001"],
            parts: [
                "carquest": ["95329"],
                "fram": ["CH12811"],
                "microgard": ["MSL10514"],
                "napa": ["100514", "2100514"],
                "premium guard": ["PG99527EX"],
                "purolator": ["PL11752", "TL11752"],
                "service champ": ["CF1752"],
                "stp": ["S45020", "S45020XL"],
                "super tech shop": ["B-12811"],
                "wix": ["WL10514"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR3387ACC",
            oemNumbers: ["15615-U3160-71", "FE00199", "FL-318", "FL-321"],
            parts: [
                "acdelco": ["PF37", "PF40", "PF47", "PF47E", "PF47F", "PF1225"],
                "carquest": ["85040", "R85040"],
                "denso": ["150-2015"],
                "ecogard": ["X111"],
                "fram": ["PH3387A", "TG3387A", "XG3387A", "FP3387A", "HM3387A"],
                "k&n": ["HP-1001", "PS-1001"],
                "microgard": ["MGL3387A", "MGL51040"],
                "mobil": ["M1-101", "M1-101A"],
                "motorcraft": ["FL-318", "FL-321"],
                "napa": ["1037", "1040", "31040", "41040"],
                "premium guard": ["PG111", "PG6161"],
                "purolator": ["L10111", "PBL10111", "PL10111", "TL10111"],
                "service champ": ["OF111"],
                "stp": ["S3387A", "S3387AXL"],
                "super tech": ["ST3387", "ST3387A"],
                "super tech shop": ["B-3387"],
                "wix": ["51037", "51040", "51040XP", "WL51003", "WL7246"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR3506ACC",
            oemNumbers: ["FL-330"],
            parts: [
                "acdelco": ["PF44", "PF46", "PF46E", "PF58", "PF59", "PF61"],
                "carquest": ["85042", "R85042"],
                "denso": ["150-2007"],
                "ecogard": ["X4006"],
                "fram": ["PH3506", "TG3506", "XG3506", "FP3506", "HM3506"],
                "k&n": ["HP-1007", "PS-1007"],
                "microgard": ["MGL3506", "MGL51042"],
                "mobil": ["M1-107", "M1-107A"],
                "motorcraft": ["FL-330"],
                "napa": ["1039", "1041", "1042", "21042", "31042", "41042"],
                "premium guard": ["PG4006"],
                "purolator": ["L14006", "PBL14006", "PL14006", "TL14006"],
                "service champ": ["OF4006"],
                "stp": ["S3506", "S3506XL"],
                "super tech": ["ST3505", "ST3506"],
                "super tech shop": ["B-3506"],
                "wix": ["51039", "51041", "51042", "51042XP", "51522"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR3614ACC",
            oemNumbers: ["16510-60B01", "16510-60B10", "16510-61A00", "16510-73001", "16510-82001", "16510-83011", "16510-87J00", "90915-YZZB1", "90915-YZZB5", "90915-YZZB9", "90915-YZZD1", "90915-YZZD3", "90915-YZZG1", "90915-YZZG2", "FL-2057", "FL-793", "FL-910", "FL-910S", "MO-409"],
            parts: [
                "acdelco": ["PF2", "PF13", "PF20", "PF53", "PF54"],
                "carquest": ["85348", "R85348"],
                "denso": ["150-1002", "150-1003", "150-2010"],
                "ecogard": ["X241"],
                "fram": ["PH3614", "TG3614", "XG3614", "FP3614", "HM3614"],
                "k&n": ["HP-1002", "PS-1002"],
                "microgard": ["MGL3614", "MGL51348"],
                "mobil": ["M1-102", "M1-102A"],
                "motorcraft": ["FL-793", "FL-910", "FL-910S", "FL-2057"],
                "napa": ["1269", "1348", "1374", "41348"],
                "premium guard": ["PG241"],
                "purolator": ["L10241", "PL10241", "TL10241"],
                "service champ": ["OF241", "POF241"],
                "stp": ["S3614", "S3614XL"],
                "super tech": ["ST3614"],
                "super tech shop": ["B-3614"],
                "wix": ["51348", "51348XP", "51762", "57000", "57023"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR3976ACC",
            oemNumbers: ["FL-896", "MO-285"],
            parts: [
                "acdelco": ["PF1070", "PF1070F"],
                "carquest": ["84620", "R84620"],
                "denso": ["150-2051"],
                "fram": ["PH3976A", "TG3976A", "XG3976A", "FP3976A", "HM3976A"],
                "k&n": ["HP-4003", "PS-4003"],
                "microgard": ["MGL3976A", "MGL57620"],
                "mobil": ["M1-403", "M1-403A"],
                "motorcraft": ["FL-896"],
                "napa": ["1604", "1607", "7620", "27620"],
                "purolator": ["L44422", "L45335", "PBL45335", "PL45335", "TL45335"],
                "service champ": ["OF4422"],
                "stp": ["S3976", "S3976XL"],
                "super tech": ["ST3976A"],
                "super tech shop": ["B-3976"],
                "wix": ["51607", "57136", "57620", "57620XE"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR4967ACC",
            oemNumbers: ["15208-53J00", "90915-YZZA1", "90915-YZZA2", "90915-YZZE1", "90915-YZZF1", "90915-YZZF2", "90915-YZZF8", "90915-YZZM1", "90915-YZZN1", "FE00308", "FL836"],
            parts: [
                "acdelco": ["PF1219", "PF1220", "PF1233", "PF1234", "PF2127", "PF2128"],
                "carquest": ["85394", "R85394"],
                "denso": ["150-1000", "150-2000"],
                "ecogard": ["X4476"],
                "fram": ["PH4967", "TG4967", "XG4967", "FP4967", "HM4967"],
                "k&n": ["HP-1003", "KN-128", "PS-1003"],
                "microgard": ["MGL4967", "MGL10332"],
                "mobil": ["M1-103", "M1-103A"],
                "motorcraft": ["FL836"],
                "napa": ["1065", "1394", "1395", "41394"],
                "premium guard": ["PG4476"],
                "purolator": ["L14476", "PL14476", "TL14476"],
                "service champ": ["OF4477"],
                "stp": ["S4967", "S4967XL"],
                "super tech": ["ST4967"],
                "super tech shop": ["B-4967"],
                "wix": ["51065", "51394", "51394XP", "51395", "51396"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR6607ACC",
            oemNumbers: ["0B631-14-302", "15208-31U00", "15208-3J400", "15208-65F0E", "15208-7B000", "15208-9E000", "15208-9F600", "15208-AA100", "15208-AA170", "15208-KA010", "15400-PFB-004", "15400-PFB-007", "15400-PFB-014", "15400-PLC-003", "15400-PLC-004", "15400-PLM-A01", "15400-PT7-005", "15400-PT7-006", "26300-02500", "26300-2Y500", "26500-35501", "42033-5410", "42033-5500", "90118-WB433", "90118-WBA40", "90118-WBA42", "FL-816"],
            parts: [
                "acdelco": ["PF57", "PF1127", "PF1230", "PF1237", "PF2132"],
                "carquest": ["85365", "R85365"],
                "denso": ["150-1008", "150-1011", "150-2002"],
                "ecogard": ["X4612"],
                "fram": ["PH6607", "TG6607", "XG6607", "FP6607"],
                "k&n": ["HP-1008", "PS-1008"],
                "microgard": ["MGL6607", "MGL51365"],
                "mobil": ["M1-108", "M1-108A"],
                "motorcraft": ["FL-816"],
                "napa": ["1365", "7040", "21358MP"],
                "premium guard": ["PG4612", "PG4620", "PG4622"],
                "purolator": ["L14612", "PBL14612", "PL14615", "TL14612"],
                "service champ": ["OF4622"],
                "stp": ["S6607", "S6607XL"],
                "super tech": ["ST6607"],
                "super tech shop": ["B-6607"],
                "wix": ["51365", "51365XP", "57002"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR9549ACC",
            oemNumbers: ["FL-2016", "FL-2016W"],
            parts: [
                "acdelco": ["PF1704"],
                "carquest": ["84311", "84312", "84313", "84314", "84323"],
                "denso": ["150-3016"],
                "fram": ["CH9549", "TG9549", "FP9549"],
                "k&n": ["HP-8026", "PS-7009", "SS-7009"],
                "microgard": ["MGL9549", "MGL57311", "MGL57312"],
                "mobil": ["M1C-651", "M1C-651A"],
                "motorcraft": ["FL-2016", "FL-2016W"],
                "napa": ["7311", "7312", "7313", "7314", "7323", "27311"],
                "premium guard": ["PG5515", "PG5526"],
                "purolator": ["L45515", "L45526", "PBL45526", "PL45515", "PL45526", "TL45526"],
                "service champ": ["CF5515"],
                "stp": ["S9549", "S9549XL"],
                "super tech shop": ["B-9549"],
                "wix": ["57311", "57312", "57313", "57314", "57323", "WL10111"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR9641ACC",
            oemNumbers: ["FL-2017A", "FL-2017B"],
            parts: [
                "acdelco": ["PF1703"],
                "carquest": ["84203", "R84203"],
                "denso": ["150-3030"],
                "fram": ["CH9641", "FP9641", "TG9641", "XG9641"],
                "k&n": ["HP-3003", "HP-7013", "PS-3003", "PS-7013"],
                "microgard": ["MGL57203", "MGL9641"],
                "mobil": ["M1C-153", "M1C-153A"],
                "motorcraft": ["FL-2017A", "FL-2017B"],
                "napa": ["7203", "27203", "37203", "47203"],
                "premium guard": ["PG5505"],
                "purolator": ["L15505", "PL15505", "TL15505"],
                "service champ": ["CF5505"],
                "stp": ["S9641", "S9641XL"],
                "super tech": ["ST9641"],
                "super tech shop": ["B-9641"],
                "wix": ["57203", "57203XP"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR9688ACC",
            oemNumbers: ["0FE3R-14-302", "15208-31U00", "15208-3J400", "15208-65F0C", "15208-7B000", "15208-9E000", "15208-9F600", "15208-AA100", "15208-AA130", "15208-AA170", "15208-KA010", "15400-PFB-004", "15400-PLC-003", "15400-PLC-004", "15400-PLM-A01", "15400-PT7-005", "15400-PT7-006", "26300-35500", "26300-35501", "26300-35505", "26320-35503", "26500-35501", "42033-5410", "42033-5500", "90915-YZZS1", "FL814"],
            parts: [
                "acdelco": ["PF57", "PF1127", "PF1222", "PF1230", "PF2057"],
                "carquest": ["84092", "85301", "85334"],
                "denso": ["150-2043"],
                "fram": ["PH9688", "TG9688", "XG9688", "FP9688", "HM9688"],
                "k&n": ["HP-1004"],
                "microgard": ["MGL9688", "MGL57092", "MGL57830"],
                "mobil": ["M1-104", "M1-104A"],
                "motorcraft": ["FL814"],
                "napa": ["1301", "1334", "7092", "7830", "21334", "27092", "27830", "31334", "41344"],
                "premium guard": ["PG4459"],
                "purolator": ["L14459", "PL14459", "TL14459"],
                "service champ": ["OF4459"],
                "stp": ["S2808", "S2808XL"],
                "super tech": ["ST3593A", "ST9688"],
                "super tech shop": ["B-9688"],
                "wix": ["51064", "51334", "51334XP", "51344", "51356", "51365", "57092", "57830", "WL7200"]
            ]
        ),
        ACCInterchangeCore(
            core: "COR9972ACC",
            oemNumbers: ["04152-31080", "04152-31090", "04152-YZZA1", "FL-2060"],
            parts: [
                "acdelco": ["PF2259"],
                "carquest": ["84047", "R84047"],
                "denso": ["150-3020"],
                "fram": ["CH9972", "FP9972", "TG9972", "XG9972"],
                "k&n": ["HP-7020", "PS-7020"],
                "microgard": ["MGL57047", "MGL9972"],
                "mobil": ["M1C-251", "M1C-251A"],
                "motorcraft": ["FL-2060"],
                "napa": ["7047", "27047", "37047", "47047"],
                "premium guard": ["PG5608"],
                "purolator": ["L25608", "PBL25608", "PL25608", "TL25608"],
                "service champ": ["CF5608"],
                "stp": ["S9972", "S9972XL"],
                "super tech": ["ST9972"],
                "super tech shop": ["B-9972"],
                "wix": ["57047", "57047XP", "WL7453"]
            ]
        ),
        ACCInterchangeCore(
            core: "PH7317",
            oemNumbers: ["15208-31U0A", "15208-65F0C", "15208-AA15A", "15208-AA160", "15400-PFB-004", "15400-PLM-A01", "15400-PLM-A02", "15400-RTA-003", "26300-35056", "26300-3E010", "FL2007", "FL821", "FL822"],
            parts: [
                "acdelco": ["PF1127", "PF2057"],
                "carquest": ["84055", "84356", "85334", "85356", "85365"],
                "denso": ["150-1009", "150-1010", "150-2003", "150-2006"],
                "fram": ["PH7317", "TG7317", "XG7317"],
                "k&n": ["HP-1010", "PS-1010"],
                "microgard": ["MGL7317", "MGL51356"],
                "mobil": ["M1-110", "M1-110A"],
                "motorcraft": ["FL821", "FL822", "FL2007"],
                "napa": ["1356", "7356", "41356", "47356"],
                "premium guard": ["PG4610", "PG4612"],
                "purolator": ["L14610", "TL14610", "PL14610"],
                "stp": ["S7317"],
                "super tech": ["ST7317"],
                "wix": ["51356", "57356", "57356XP"]
            ]
        )
    ]
}
