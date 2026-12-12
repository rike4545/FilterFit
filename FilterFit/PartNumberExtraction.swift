//
//  PartNumberExtraction.swift
//  FilterFit
//
//  Chooses the filter part number from the text Vision reads off a package.
//  Vision returns every printed line, so the scanner has to pick one token out
//  of many. A first-match scan returned "SAE-5W" for "SAE 5W-30", missed Mobil's
//  "M1-103" and WIX's "51394", and cut "90915-YZZF2" down to "YZZF2". These
//  rules keep the printed number whole and prefer one the catalogue lists.
//

import Foundation

enum PartNumberExtraction {

    /// The most likely part number in `text`, or nil when nothing looks like one.
    ///
    /// Candidates are ranked, lowest first:
    /// 0. a number the catalogue lists,
    /// 1. letters and digits, 4 to 12 characters (FRAM PH4967, 90915-YZZF2),
    /// 2. digits only, 4 to 8 characters, not a year (WIX 51394, Bosch 3330).
    /// Ties go to the token printed first.
    static func bestCandidate(in text: String) -> String? {
        var best: (rank: Int, value: String)?
        for candidate in candidates(in: text) {
            guard let rank = tier(of: candidate.value, after: candidate.previous) else { continue }
            if let current = best, current.rank <= rank { continue }
            best = (rank, candidate.value)
        }
        return best?.value
    }

    // MARK: Candidates

    private struct Candidate {
        let value: String
        /// The token printed just before this one, so a labelled number can be skipped.
        let previous: String
    }

    /// Every token, plus the joined form of each prefix-and-number pair ("PH 4967").
    private static func candidates(in text: String) -> [Candidate] {
        let tokens = tokenize(text)
        var result: [Candidate] = []
        for (index, token) in tokens.enumerated() {
            let previous = index > 0 ? tokens[index - 1] : ""
            result.append(Candidate(value: token, previous: previous))

            // Some packs print the prefix and the number apart.
            let next = index + 1 < tokens.count ? tokens[index + 1] : ""
            if canPrefix(token), next.count >= 3, isDigitsOnly(next) {
                result.append(Candidate(value: token + next, previous: previous))
            }
        }
        return result
    }

    /// Runs of letters and digits, with a hyphen kept inside a number.
    private static func tokenize(_ text: String) -> [String] {
        let upper = text.uppercased()
        guard let expression = try? NSRegularExpression(pattern: #"[A-Z0-9]+(?:-[A-Z0-9]+)*"#) else {
            return []
        }
        let nsText = upper as NSString
        return expression.matches(in: upper, range: NSRange(location: 0, length: nsText.length)).map {
            nsText.substring(with: $0.range)
        }
    }

    /// Two to four letters that may lead a number, excluding brands, labels and units.
    private static func canPrefix(_ token: String) -> Bool {
        (2...4).contains(token.count)
            && token.allSatisfy { ("A"..."Z").contains($0) }
            && !notAPrefix.contains(token)
    }

    private static func isDigitsOnly(_ token: String) -> Bool {
        !token.isEmpty && token.allSatisfy { ("0"..."9").contains($0) }
    }

    // MARK: Ranking

    /// The tier of a candidate, or nil when it cannot be a part number.
    private static func tier(of value: String, after previous: String) -> Int? {
        let number = CrossReferenceCatalog.normalize(value)
        guard number.count >= 4, number.contains(where: { $0.isNumber }) else { return nil }
        guard !labels.contains(previous), !isLabelled(number) else { return nil }

        let isCatalogued = catalogNumbers.contains(number)
        if number.allSatisfy({ $0.isNumber }) {
            guard number.count <= 8, !isYear(number) else { return nil }
            return isCatalogued ? 0 : 2
        }
        guard number.count <= 12 else { return nil }
        return isCatalogued ? 0 : 1
    }

    /// Viscosity grades, units and standards that read like numbers: "5W-30", "32OZ", "ISO9001".
    private static func isLabelled(_ number: String) -> Bool {
        number.hasPrefix("SAE") || number.hasPrefix("ISO")
            || number.range(of: #"\d{1,2}W\d{2}"#, options: .regularExpression) != nil
            || number.range(of: #"^\d+(OZ|QT|ML|MM|CM|KM|PSI|LBS?|IN|FT|GAL)$"#, options: .regularExpression) != nil
    }

    /// A four-digit year is a date on a package, not a part number.
    private static func isYear(_ number: String) -> Bool {
        number.count == 4 && (number.hasPrefix("19") || number.hasPrefix("20"))
    }

    // MARK: Word lists

    /// Words that print before a number that is not a part number: "LOT 20251201".
    private static let labels: Set<String> = [
        "LOT", "DATE", "QTY", "UPC", "EAN", "SKU", "MFG", "MADE", "ISO", "SAE",
    ]

    /// Tokens that never join the digits after them into one number: brands, labels
    /// and units. "WIX 51394" is WIX and then the number, not "WIX51394".
    private static let notAPrefix: Set<String> = [
        "WIX", "XP", "FRAM", "STP", "BOSCH", "MOBIL", "PUROLATOR", "NAPA", "ACDELCO",
        "AMSOIL", "BALDWIN", "PENNZOIL", "INTERFIL", "TRICO", "PIAA", "OIL", "FILTER",
        "GOLD", "PLATINUM", "EXTENDED", "SYNTHETIC", "PREMIUM", "GUARD", "ECOGARD",
        "ULTRA", "CARTRIDGE", "ENGINE", "AIR", "CABIN", "CORE", "SPIN", "ON", "SERVICE",
        "CHAMP", "ORIGINAL", "MOTORCRAFT", "RAIN", "LIFE", "SPECIAL", "PACK",
        "LOT", "DATE", "QTY", "UPC", "EAN", "SKU", "MFG", "MADE", "ISO", "SAE",
        "ML", "OZ", "QT", "MM", "CM", "KM", "PSI", "LB", "LBS", "GAL", "FT", "IN", "KG",
    ]

    /// Every catalogued number, normalised, so a candidate is checked in one lookup.
    private static let catalogNumbers: Set<String> = Set(
        CrossReferenceCatalog.groups.flatMap { group in
            group.parts.map { CrossReferenceCatalog.normalize($0.partNumber) }
        }
    )
}
