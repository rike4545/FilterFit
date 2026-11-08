import Foundation

// MARK: - Tire DOT code (Tire Identification Number)
//
// Every tire sold in the US carries a Tire Identification Number after the
// letters "DOT", defined by 49 CFR 574.5:
//
//   DOT  XB9  R4M2LL  2419
//        │    │       └── date code: week 24 of 2019 (four digits since 2000)
//        │    └── manufacturer's code: six symbols on new-format TINs
//        └── plant code: three symbols (older plants used two until 2025)
//
// Older-format TINs (two-symbol plant code) carry a two-symbol size code and
// up to four optional symbols, so a TIN runs from 7 symbols (a retread: plant
// plus date) to 13 (the current format). Tires made before 2000 used a
// three-digit date code (week plus the last digit of the year), which does not
// say which decade the tire is from.
//
// The TIN may only use the digits and the letters A B C D E F H J K L M N P R
// T U V W X Y. G, I, O, Q, S and Z are never part of a TIN, which is what makes
// OCR clean-up safe: when the camera reads an "O" in a TIN it can only be a 0.
//
// PRECISION RULE — the same one the rest of the app follows: this parser
// reports only what is printed on the tire. It does not look up who made the
// tire from the plant code, because the app has no verified plant-code table;
// recall lookups are handed to the official USTMA and NHTSA tools instead.

struct TireDOTCode: Hashable, Sendable {
    /// Two or three symbols identifying the factory.
    let plantCode: String
    /// Size code plus optional manufacturer symbols. Empty on a retread TIN.
    let manufacturerCode: String
    /// The date code exactly as printed: four digits, or three before 2000.
    let dateCode: String
    /// Week of manufacture, 1–53. Week 01 is the first full Sunday–Saturday
    /// week of the year.
    let week: Int
    /// Year of manufacture. Nil for a pre-2000 three-digit code, whose decade
    /// is not encoded.
    let year: Int?
    /// The groups before the date code as they were spaced on the sidewall
    /// (or typed). Kept for display, because where a two- or three-symbol
    /// plant code ends is not always clear from the symbols alone.
    let printedGroups: [String]

    var isPre2000: Bool { year == nil }

    /// The TIN with its groups separated, as it reads on the sidewall.
    var tin: String {
        (printedGroups + [dateCode])
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    var displayString: String { "DOT \(tin)" }

    /// The TIN with no spaces — the form recall lookups accept.
    var compactTIN: String { plantCode + manufacturerCode + dateCode }

    /// Sunday that starts the week of manufacture, in UTC.
    var productionWeekStart: Date? {
        guard let year else { return nil }
        return TireDOTParser.startOfWeek(week, year: year)
    }

    /// Saturday that ends the week of manufacture, in UTC.
    var productionWeekEnd: Date? {
        productionWeekStart.map { $0.addingTimeInterval(6 * 86_400) }
    }
}

// MARK: - Parser

enum TireDOTParser {

    /// Letters permitted in a TIN (49 CFR 574.5(f)).
    static let allowedLetters: Set<Character> = Set("ABCDEFHJKLMNPRTUVWXY")

    /// Reads a DOT code out of free text — an OCR transcript or something the
    /// user typed.
    ///
    /// - Parameters:
    ///   - text: The text to search.
    ///   - requiresDOTPrefix: When true (camera input), only text after the
    ///     word "DOT" is considered, so stray sidewall numbers such as load
    ///     ratings are never mistaken for a TIN. When false (typed input), a
    ///     TIN without the "DOT" prefix is accepted too.
    ///   - now: The reference date, injected for tests. A date code later than
    ///     this is treated as a misread and rejected.
    static func parse(_ text: String, requiresDOTPrefix: Bool = true, now: Date = Date()) -> TireDOTCode? {
        let tokens = tokenize(text)
        guard !tokens.isEmpty else { return nil }

        var starts: [Int] = []
        for (index, token) in tokens.enumerated() where isDOTMarker(token) {
            starts.append(index + 1)
        }
        if starts.isEmpty && !requiresDOTPrefix {
            starts = [0]
        }

        for start in starts {
            let following = Array(tokens[start..<min(tokens.count, start + 7)])
            if let code = bestCode(in: following, now: now) {
                return code
            }
        }
        return nil
    }

    // MARK: Tokens

    /// Uppercases, turns punctuation into spaces and splits a "DOT" that OCR
    /// glued to the next group ("DOTXB9" → "DOT", "XB9").
    static func tokenize(_ text: String) -> [String] {
        let cleaned = String(text.uppercased().map { $0.isLetter || $0.isNumber ? $0 : " " })
        var tokens: [String] = []
        for raw in cleaned.split(separator: " ").map(String.init) {
            if raw.count > 3, let prefix = ["DOT", "D0T"].first(where: { raw.hasPrefix($0) }) {
                tokens.append(prefix)
                tokens.append(String(raw.dropFirst(prefix.count)))
            } else {
                tokens.append(raw)
            }
        }
        return tokens
    }

    static func isDOTMarker(_ token: String) -> Bool {
        token == "DOT" || token == "D0T"
    }

    /// Maps the letters a TIN can never contain to the digits OCR confuses
    /// them with, then rejects the group if anything illegal is left.
    static func normalizedGroup(_ token: String) -> String? {
        let mapped = String(token.map { character -> Character in
            switch character {
            case "O", "Q": return "0"
            case "I": return "1"
            case "Z": return "2"
            case "S": return "5"
            case "G": return "6"
            default: return character
            }
        })
        let isLegal = mapped.allSatisfy { $0.isNumber || allowedLetters.contains($0) }
        return isLegal ? mapped : nil
    }

    /// The date-code group, read as digits. Letters that look like digits are
    /// mapped because the date code is numeric by definition — but at least
    /// two real digits are required, so a word is never turned into a date.
    static func normalizedDateDigits(_ token: String) -> String? {
        guard token.count == 3 || token.count == 4 else { return nil }
        guard token.filter(\.isNumber).count >= 2 else { return nil }
        let mapped = String(token.map { character -> Character in
            switch character {
            case "O", "Q", "D": return "0"
            case "I", "L": return "1"
            case "Z": return "2"
            case "S": return "5"
            case "G": return "6"
            case "B": return "8"
            default: return character
            }
        })
        return mapped.allSatisfy(\.isNumber) ? mapped : nil
    }

    // MARK: Candidates

    private struct Candidate {
        let body: [String]
        let date: String
        let code: TireDOTCode
        var length: Int { body.joined().count + date.count }
    }

    /// Walks the groups after "DOT", trying each as the date code, and keeps
    /// the reading that best matches a real TIN length.
    private static func bestCode(in tokens: [String], now: Date) -> TireDOTCode? {
        var body: [String] = []
        var fourDigit: [Candidate] = []
        var threeDigit: [Candidate] = []
        var merged: [Candidate] = []

        for token in tokens {
            let bodyLength = body.joined().count

            if let digits = normalizedDateDigits(token), (2...9).contains(bodyLength) {
                if let code = makeCode(body: body, date: digits, now: now) {
                    let candidate = Candidate(body: body, date: digits, code: code)
                    if digits.count == 4 { fourDigit.append(candidate) } else { threeDigit.append(candidate) }
                }
            }

            // A date code OCR ran into the previous group: "R4M2LL2419".
            if token.count > 4, let group = normalizedGroup(token) {
                let tail = String(group.suffix(4))
                let head = String(group.dropLast(4))
                let mergedBody = body + [head]
                if tail.allSatisfy(\.isNumber), (2...9).contains(mergedBody.joined().count),
                   let code = makeCode(body: mergedBody, date: tail, now: now) {
                    merged.append(Candidate(body: mergedBody, date: tail, code: code))
                }
            }

            guard let group = normalizedGroup(token) else { break }
            body.append(group)
            if body.joined().count > 13 { break }
        }

        func pick(_ candidates: [Candidate]) -> TireDOTCode? {
            let fitting = candidates.filter { (7...13).contains($0.length) }
            if let current = fitting.first(where: { $0.length == 13 }) { return current.code }
            return fitting.max(by: { $0.length < $1.length })?.code
        }

        // A separate four-digit group is how the date is printed on almost
        // every tire, so it wins. A glued group is the next best reading. A
        // three-digit code is accepted last, because a four-digit code with a
        // digit missed would otherwise read as a pre-2000 tire.
        return pick(fourDigit) ?? pick(merged) ?? pick(threeDigit)
    }

    private static func makeCode(body: [String], date: String, now: Date) -> TireDOTCode? {
        guard let first = body.first, first.count >= 2 else { return nil }

        // The plant code is the first two or three symbols. On a current TIN
        // it is three; OCR usually keeps it as its own group.
        let joined = body.joined()
        let plantLength = first.count <= 3 ? first.count : (joined.count + date.count == 13 ? 3 : 2)
        let plant = String(joined.prefix(plantLength))
        let rest = String(joined.dropFirst(plantLength))
        guard rest.count <= 6 else { return nil }

        let digits = Array(date)
        guard let week = Int(String(digits[0...1])), (1...53).contains(week) else { return nil }

        if digits.count == 3 {
            return TireDOTCode(plantCode: plant, manufacturerCode: rest, dateCode: date, week: week, year: nil, printedGroups: body)
        }

        guard let yy = Int(String(digits[2...3])) else { return nil }
        let year = 2000 + yy
        guard let weekStart = startOfWeek(week, year: year), weekStart <= now else { return nil }

        return TireDOTCode(plantCode: plant, manufacturerCode: rest, dateCode: date, week: week, year: year, printedGroups: body)
    }

    // MARK: Calendar

    static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// Week 01 is the first full calendar week, Sunday through Saturday
    /// (49 CFR 574.5): 0109 is January 4–10, 2009.
    static func startOfWeek(_ week: Int, year: Int) -> Date? {
        let calendar = utcCalendar
        guard let januaryFirst = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) else {
            return nil
        }
        let weekday = calendar.component(.weekday, from: januaryFirst) // 1 = Sunday
        let daysToSunday = (8 - weekday) % 7
        return calendar.date(byAdding: .day, value: daysToSunday + (week - 1) * 7, to: januaryFirst)
    }
}

// MARK: - Age

/// How old a tire is and what the published guidance says about that age.
///
/// There is no federal tire-age limit: NHTSA defers to vehicle and tire
/// manufacturers. Several automakers say to replace tires six years after
/// production regardless of tread, and tire makers advise annual inspection
/// after five years and replacement no later than ten.
struct TireAgeAssessment: Hashable, Sendable {
    enum Status: Hashable, Sendable {
        case good
        case inspectAnnually
        case pastSixYears
        case replace
    }

    let status: Status
    /// Whole months since the start of the production week. Nil for a
    /// pre-2000 code.
    let ageInMonths: Int?

    init(code: TireDOTCode, now: Date = Date()) {
        guard let start = code.productionWeekStart else {
            // Any three-digit code is from the 1990s or earlier.
            status = .replace
            ageInMonths = nil
            return
        }

        let months = max(0, TireDOTParser.utcCalendar.dateComponents([.month], from: start, to: now).month ?? 0)
        ageInMonths = months

        switch months {
        case ..<60: status = .good
        case 60..<72: status = .inspectAnnually
        case 72..<120: status = .pastSixYears
        default: status = .replace
        }
    }

    var ageDescription: String {
        guard let ageInMonths else { return "Over 25 years old" }
        let years = ageInMonths / 12
        let months = ageInMonths % 12
        switch (years, months) {
        case (0, 0): return "Less than 1 month old"
        case (0, let m): return m == 1 ? "1 month old" : "\(m) months old"
        case (let y, 0): return y == 1 ? "1 year old" : "\(y) years old"
        default:
            let yearPart = years == 1 ? "1 year" : "\(years) years"
            let monthPart = months == 1 ? "1 month" : "\(months) months"
            return "\(yearPart), \(monthPart) old"
        }
    }

    /// The verdict in a few words — the first thing the user reads.
    var title: String {
        switch status {
        case .good: return "Good — age isn't a concern"
        case .inspectAnnually: return "Getting older — inspect yearly"
        case .pastSixYears: return "Over 6 years — consider replacing"
        case .replace: return "Too old — replace this tire"
        }
    }

    /// Why the verdict is what it is, in plain words.
    var meaning: String {
        switch status {
        case .good:
            return "This tire is well within the age tire and vehicle makers recommend."
        case .inspectAnnually:
            return "After 5 years, rubber starts to age even when the tread still looks good."
        case .pastSixYears:
            return "Some carmakers say to replace tires 6 years after they were made, no matter how much tread is left."
        case .replace:
            if ageInMonths == nil {
                return "The date on this tire has only 3 digits, which means it was made before 2000."
            }
            return "Tire makers say to replace tires no later than 10 years after they were made, even if they look fine."
        }
    }

    /// The one thing to do next.
    var action: String {
        switch status {
        case .good:
            return "Keep checking tread depth and tire pressure."
        case .inspectAnnually:
            return "Have a tire shop inspect it once a year."
        case .pastSixYears:
            return "Check your owner's manual and plan to replace it soon."
        case .replace:
            if ageInMonths == nil {
                return "Replace this tire. If the code after DOT ends in 4 digits, scan it again."
            }
            return "Replace this tire. Aged rubber can fail even when the tread looks good."
        }
    }
}
