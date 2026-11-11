import Foundation

/// Drivetrain as the tire guidance needs it. It is chosen on the tire screen for
/// each visit rather than stored on the vehicle, so the garage data is unchanged.
enum Drivetrain: String, CaseIterable, Identifiable {
    case frontWheel
    case rearWheel
    case allWheel
    case notSure

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .frontWheel: return "FWD"
        case .rearWheel: return "RWD"
        case .allWheel: return "AWD"
        case .notSure: return "Not sure"
        }
    }

    /// Whether the all-wheel-drive replacement rules apply. An unknown drivetrain
    /// takes the stricter rules: replacing all four is safe on any car, but a
    /// one- or two-tire swap on an AWD car can damage its drivetrain.
    var usesAllWheelRules: Bool {
        self == .allWheel || self == .notSure
    }
}

/// One of the four tire positions.
enum TirePosition: CaseIterable {
    case leftFront
    case rightFront
    case leftRear
    case rightRear

    /// Short form, for compact display.
    var code: String {
        switch self {
        case .leftFront: return "LF"
        case .rightFront: return "RF"
        case .leftRear: return "LR"
        case .rightRear: return "RR"
        }
    }

    /// Spelled out, because "LF → RR" is easy to misread at a glance.
    var name: String {
        switch self {
        case .leftFront: return "left front"
        case .rightFront: return "right front"
        case .leftRear: return "left rear"
        case .rightRear: return "right rear"
        }
    }

    var isLeft: Bool { self == .leftFront || self == .leftRear }
    var isFront: Bool { self == .leftFront || self == .rightFront }
}

/// A single tire's move from one position to another.
struct TireMove: Equatable {
    let from: TirePosition
    let to: TirePosition

    var text: String { "\(from.name) → \(to.name)" }
}

struct RotationPattern: Identifiable, Equatable {
    let id: String
    let title: String
    let moves: [TireMove]
}

enum ReplacementCount: Int, CaseIterable, Identifiable {
    case one = 1
    case two
    case three
    case four

    var id: Int { rawValue }

    var title: String {
        rawValue == 1 ? "1 tire" : "\(rawValue) tires"
    }
}

enum ReplacementAdvice: Equatable {
    /// One tire on front- or rear-wheel drive.
    case replaceOne
    /// Two tires on front- or rear-wheel drive: the new pair goes on the rear.
    case newPairOnRear
    /// All-wheel drive, or unknown, with fewer than four tires.
    case fullSetUnlessWithinLimit
    /// All four tires, on any drivetrain.
    case replaceAllFour
    /// Three tires on front- or rear-wheel drive, which the sources don't cover.
    case notCovered
}

/// Rotation and replacement rules by drivetrain. Each rule is drawn from
/// published tire-maker and retailer guidance; the owner's manual overrides it.
enum TireGuidance {
    /// The tread-depth difference, in 32nds of an inch, the app treats as the
    /// all-wheel-drive limit. Two is the tightest figure the sources give (Subaru).
    /// Some manuals allow more, and the copy says so.
    static let awdTreadLimit32nds = 2

    static var awdTreadLimitMillimetres: Double {
        Double(awdTreadLimit32nds) * 25.4 / 32
    }

    static let rotationInterval = "Every 5,000 to 8,000 miles, or as your owner's manual says."

    static let directionalNote = "Directional tires have an arrow on the sidewall. They must stay on their own side and move only front to rear."

    static let staggeredNote = "If your front and rear tires are different sizes, rotation may not be possible at all. Check the owner's manual first. Run-flat tires should be inspected before any rotation."

    static let allWheelPatternNote = "Sources differ on the all-wheel-drive pattern. Use the one in your owner's manual if it gives one."

    static let sourcesNote = "Based on published guidance from tire makers and retailers. Your owner's manual overrides it."

    // MARK: Rotation

    private static let frontWheelMoves: [TireMove] = [
        TireMove(from: .leftFront, to: .leftRear),
        TireMove(from: .rightFront, to: .rightRear),
        TireMove(from: .leftRear, to: .rightFront),
        TireMove(from: .rightRear, to: .leftFront),
    ]

    private static let rearWheelMoves: [TireMove] = [
        TireMove(from: .leftRear, to: .leftFront),
        TireMove(from: .rightRear, to: .rightFront),
        TireMove(from: .leftFront, to: .rightRear),
        TireMove(from: .rightFront, to: .leftRear),
    ]

    private static let crisscrossMoves: [TireMove] = [
        TireMove(from: .leftFront, to: .rightRear),
        TireMove(from: .rightFront, to: .leftRear),
        TireMove(from: .leftRear, to: .rightFront),
        TireMove(from: .rightRear, to: .leftFront),
    ]

    /// Directional tires move front to rear, each staying on its own side.
    static let directionalPattern = RotationPattern(
        id: "directional",
        title: "Directional tires: front to rear only",
        moves: [
            TireMove(from: .leftFront, to: .leftRear),
            TireMove(from: .leftRear, to: .leftFront),
            TireMove(from: .rightFront, to: .rightRear),
            TireMove(from: .rightRear, to: .rightFront),
        ]
    )

    static func rotationPatterns(for drivetrain: Drivetrain) -> [RotationPattern] {
        let frontWheel = RotationPattern(
            id: "front-wheel", title: "Front-wheel drive pattern", moves: frontWheelMoves
        )
        let rearWheel = RotationPattern(
            id: "rear-wheel", title: "Rear-wheel drive pattern", moves: rearWheelMoves
        )
        let crisscross = RotationPattern(
            id: "crisscross", title: "Crisscross (X) pattern", moves: crisscrossMoves
        )
        let frontToRear = RotationPattern(
            id: "front-to-rear", title: "Fronts straight back, rears crossed forward", moves: frontWheelMoves
        )

        switch drivetrain {
        case .frontWheel: return [frontWheel]
        case .rearWheel: return [rearWheel]
        // Sources disagree on the all-wheel-drive pattern, so both are shown.
        case .allWheel, .notSure: return [crisscross, frontToRear]
        }
    }

    // MARK: Replacement

    static func replacementAdvice(for drivetrain: Drivetrain, count: ReplacementCount) -> ReplacementAdvice {
        if count == .four { return .replaceAllFour }
        if drivetrain.usesAllWheelRules { return .fullSetUnlessWithinLimit }
        switch count {
        case .one: return .replaceOne
        case .two: return .newPairOnRear
        case .three: return .notCovered
        case .four: return .replaceAllFour
        }
    }

    /// Plain-language advice for one replacement, with a caveat in front when the
    /// drivetrain is unknown.
    static func adviceText(for advice: ReplacementAdvice, drivetrain: Drivetrain) -> String {
        let caveat = drivetrain == .notSure
            ? "Drivetrain unknown, so these are the stricter all-wheel-drive rules, which are safe on any car. "
            : ""
        let body: String
        switch advice {
        case .replaceOne:
            body = "Replace just this tire if the new one matches the others in size, load index, speed rating and construction, and the rest have similar tread. There is no fixed rule for where a single tire goes. If the new tire's tread is much deeper than its partner, ask a shop how to place it."
        case .newPairOnRear:
            body = "Put the new pair on the rear axle and move the worn pair to the front. Deeper tread at the back resists hydroplaning, so the rear is less likely to lose grip first in the wet. The new tires should match the existing size."
        case .fullSetUnlessWithinLimit:
            body = "Replace all four, unless the tread difference between the new tire and the others stays within \(awdTreadLimit32nds)/32″ (about \(String(format: "%.1f", awdTreadLimitMillimetres)) mm). Many all-wheel-drive systems allow up to about 4/32″, and some allow less. Your owner's manual sets the real limit. Mixing new and worn tires can leave front and rear sizes out of step, which can strain the drivetrain."
        case .replaceAllFour:
            body = "Replace all four. It is the simplest way to keep tread even, and it works on any drivetrain."
        case .notCovered:
            body = "The sources checked don't cover replacing three tires on this drivetrain. Check your owner's manual first. If you're unsure, replace all four."
        }
        return caveat + body
    }
}
