import Foundation

/// What checking a VIN finds before anything is decoded.
enum VINCheck: Equatable {
    /// Nothing typed yet.
    case empty
    /// Letters I, O and Q are never used in a VIN, and punctuation isn't either.
    /// The text lists the characters that aren't allowed, such as "I, O".
    case invalidCharacters(String)
    /// Fewer than 11 characters: too few for NHTSA to decode.
    case tooShort(count: Int)
    /// More than 17 characters. A VIN has exactly 17.
    case tooLong(count: Int)
    /// 11 to 16 characters. Older VINs can be this short, but details may be missing.
    case shortOfFull(count: Int)
    /// A full 17-character VIN whose check digit is right.
    case checkDigitMatches
    /// A full VIN whose ninth character should be `expected`. North American VINs
    /// must carry a correct check digit; many vehicles elsewhere don't use one.
    case checkDigitMismatch(expected: Character, northAmerican: Bool)

    /// Whether the VIN is worth sending to NHTSA. A check digit mismatch is only a
    /// warning: a typo may still decode, and a vehicle from elsewhere may be right.
    var allowsDecode: Bool {
        switch self {
        case .empty, .invalidCharacters, .tooShort, .tooLong:
            return false
        case .shortOfFull, .checkDigitMatches, .checkDigitMismatch:
            return true
        }
    }
}

/// Checks a VIN as it is typed, and reads one out of scanned text. The rules follow
/// the North American VIN standard: 17 characters, no I, O or Q, and a check digit
/// in the ninth position.
enum VINChecker {

    /// The VIN as the checks see it: upper case, with spaces and hyphens removed,
    /// since VINs are often written in groups.
    static func cleaned(_ raw: String) -> String {
        raw.uppercased().filter { !$0.isWhitespace && $0 != "-" }
    }

    static func check(_ raw: String) -> VINCheck {
        let vin = cleaned(raw)
        guard !vin.isEmpty else { return .empty }

        var rejected: [Character] = []
        for character in vin where !isAllowed(character) && !rejected.contains(character) {
            rejected.append(character)
        }
        guard rejected.isEmpty else {
            return .invalidCharacters(rejected.map { String($0) }.joined(separator: ", "))
        }

        let count = vin.count
        if count < 11 { return .tooShort(count: count) }
        if count > 17 { return .tooLong(count: count) }
        if count < 17 { return .shortOfFull(count: count) }

        let characters = Array(vin)
        let expected = expectedCheckDigit(characters)
        guard characters[8] != expected else { return .checkDigitMatches }
        return .checkDigitMismatch(expected: expected, northAmerican: isNorthAmerican(vin))
    }

    /// The character a 17-character VIN should carry in its ninth position, or nil
    /// when the text is not 17 valid VIN characters.
    static func checkDigit(for raw: String) -> Character? {
        let characters = Array(cleaned(raw))
        guard characters.count == 17, characters.allSatisfy(isAllowed) else { return nil }
        return expectedCheckDigit(characters)
    }

    /// The model year a VIN's tenth character stands for. The codes repeat every 30
    /// years, so the later cycle is used unless it would be more than a year ahead.
    static func modelYear(tenthCharacter: Character, now: Int) -> Int? {
        let code = tenthCharacter.uppercased()
        guard code.count == 1, let letter = code.first,
              let index = modelYearCodes.firstIndex(of: letter) else { return nil }
        let firstCycle = 1980 + index
        let secondCycle = firstCycle + 30
        return secondCycle <= now + 1 ? secondCycle : firstCycle
    }

    /// Reads a VIN out of scanned text. OCR often reads O and Q as 0 and I as 1,
    /// and a VIN never uses those letters, so they are read as digits. The VIN may
    /// also run into a label such as "VIN", so every 17-character window is tried,
    /// and the first one whose check digit is right wins. Without one, the first
    /// run that is exactly 17 characters long is used, so a VIN with a typo still
    /// comes back and the checker can flag it.
    static func extractVIN(fromScannedText text: String) -> String? {
        let mapped = text.uppercased().map { character -> Character in
            switch character {
            case "I": return "1"
            case "O", "Q": return "0"
            default: return character
            }
        }

        var runs: [[Character]] = []
        var current: [Character] = []
        for character in mapped {
            if character.isASCII && (character.isLetter || character.isNumber) {
                current.append(character)
            } else if !current.isEmpty {
                runs.append(current)
                current = []
            }
        }
        if !current.isEmpty { runs.append(current) }

        var windows: [[Character]] = []
        for run in runs where run.count >= 17 {
            for start in 0...(run.count - 17) {
                windows.append(Array(run[start..<(start + 17)]))
            }
        }

        if let verified = windows.first(where: { isValidCheckDigit($0) }) {
            return String(verified)
        }
        if let exact = runs.first(where: { $0.count == 17 }) {
            return String(exact)
        }
        return windows.first.map { String($0) }
    }

    // MARK: Internals

    /// Each character's value in the check digit calculation. Digits stand for
    /// themselves, and the letters count 1 to 9 while skipping I, O and Q.
    private static let values: [Character: Int] = {
        var table: [Character: Int] = [:]
        for digit in 0...9 {
            table[Character(String(digit))] = digit
        }
        let letters: [Character: Int] = [
            "A": 1, "B": 2, "C": 3, "D": 4, "E": 5, "F": 6, "G": 7, "H": 8,
            "J": 1, "K": 2, "L": 3, "M": 4, "N": 5, "P": 7, "R": 9,
            "S": 2, "T": 3, "U": 4, "V": 5, "W": 6, "X": 7, "Y": 8, "Z": 9
        ]
        table.merge(letters) { current, _ in current }
        return table
    }()

    /// The weight of each of the 17 positions in the check digit calculation. The
    /// ninth position, where the check digit itself sits, has weight 0.
    private static let weights = [8, 7, 6, 5, 4, 3, 2, 10, 0, 9, 8, 7, 6, 5, 4, 3, 2]

    /// The tenth-position codes for model years 1980 to 2039, in order. U, Z, 0 and
    /// the letters I, O and Q are never used, so each cycle has 30 codes.
    private static let modelYearCodes: [Character] = Array("ABCDEFGHJKLMNPRSTVWXY123456789")

    private static func isAllowed(_ character: Character) -> Bool {
        guard character.isASCII, character.isLetter || character.isNumber else { return false }
        return !"IOQ".contains(character)
    }

    private static func isNorthAmerican(_ vin: String) -> Bool {
        guard let first = vin.first else { return false }
        return "12345".contains(first)
    }

    private static func isValidCheckDigit(_ characters: [Character]) -> Bool {
        guard characters.count == 17, characters.allSatisfy({ isAllowed($0) }) else { return false }
        return characters[8] == expectedCheckDigit(characters)
    }

    /// The check digit for 17 valid characters: a weighted sum taken modulo 11.
    /// A remainder of 10 is written as X.
    private static func expectedCheckDigit(_ characters: [Character]) -> Character {
        let total = zip(characters, weights).reduce(0) { sum, pair in
            sum + (values[pair.0] ?? 0) * pair.1
        }
        let remainder = total % 11
        return remainder == 10 ? "X" : Character(String(remainder))
    }
}
