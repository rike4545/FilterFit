//
//  TireGuidanceTests.swift
//  FilterFitTests
//
//  Guards the rules that would be silently wrong in the UI: a rotation that
//  sends two tires to one spot, a partial replacement offered on an all-wheel-
//  drive car, or an unknown drivetrain that gets the lenient rules.
//

import Testing
@testable import FilterFit

struct TireGuidanceTests {

    @Test func aTwoTireSwapOnFrontOrRearDriveGoesOnTheRear() async throws {
        #expect(TireGuidance.replacementAdvice(for: .frontWheel, count: .two) == .newPairOnRear)
        #expect(TireGuidance.replacementAdvice(for: .rearWheel, count: .two) == .newPairOnRear)
    }

    @Test func aSingleTireIsAllowedOnFrontOrRearDrive() async throws {
        #expect(TireGuidance.replacementAdvice(for: .frontWheel, count: .one) == .replaceOne)
        #expect(TireGuidance.replacementAdvice(for: .rearWheel, count: .one) == .replaceOne)
    }

    @Test func allWheelDriveNeverAcceptsAPartialReplacementOutright() async throws {
        for count in [ReplacementCount.one, .two, .three] {
            #expect(TireGuidance.replacementAdvice(for: .allWheel, count: count) == .fullSetUnlessWithinLimit)
        }
    }

    @Test func anUnknownDrivetrainTakesTheStricterAllWheelRules() async throws {
        // Replacing all four is safe on any car. A partial swap on an AWD car is
        // not, so the unknown case must never get the lenient rules.
        for count in ReplacementCount.allCases {
            #expect(
                TireGuidance.replacementAdvice(for: .notSure, count: count)
                    == TireGuidance.replacementAdvice(for: .allWheel, count: count)
            )
        }
    }

    @Test func fourTiresIsAFullSetOnAnyDrivetrain() async throws {
        for drivetrain in Drivetrain.allCases {
            #expect(TireGuidance.replacementAdvice(for: drivetrain, count: .four) == .replaceAllFour)
        }
    }

    @Test func threeTiresOnFrontOrRearDriveIsMarkedAsNotCovered() async throws {
        #expect(TireGuidance.replacementAdvice(for: .frontWheel, count: .three) == .notCovered)
        #expect(TireGuidance.replacementAdvice(for: .rearWheel, count: .three) == .notCovered)
    }

    @Test func everyRotationPatternMovesEachTireExactlyOnce() async throws {
        // A typo that sends two tires to one spot, or leaves one out, would pass
        // every other check. This checks each pattern is a true permutation.
        var patterns = Drivetrain.allCases.flatMap { TireGuidance.rotationPatterns(for: $0) }
        patterns.append(TireGuidance.directionalPattern)
        for pattern in patterns {
            #expect(Set(pattern.moves.map(\.from)) == Set(TirePosition.allCases),
                    "\(pattern.id) moves tires from the wrong positions")
            #expect(Set(pattern.moves.map(\.to)) == Set(TirePosition.allCases),
                    "\(pattern.id) moves tires to the wrong positions")
        }
    }

    @Test func directionalTiresStayOnTheirOwnSideAndMoveFrontToRear() async throws {
        for move in TireGuidance.directionalPattern.moves {
            #expect(move.from.isLeft == move.to.isLeft, "\(move.text) changes sides")
            #expect(move.from.isFront != move.to.isFront, "\(move.text) does not change between front and rear")
        }
    }

    @Test func frontAndRearDrivePatternsAreDifferent() async throws {
        let front = TireGuidance.rotationPatterns(for: .frontWheel)[0].moves
        let rear = TireGuidance.rotationPatterns(for: .rearWheel)[0].moves
        #expect(front != rear)
    }

    @Test func allWheelDriveShowsBothPatternsSoTheManualDecides() async throws {
        #expect(TireGuidance.rotationPatterns(for: .allWheel).count == 2)
        #expect(TireGuidance.rotationPatterns(for: .notSure).count == 2)
    }

    @Test func theAllWheelDriveLimitIsTwoThirtySecondsOfAnInch() async throws {
        #expect(TireGuidance.awdTreadLimit32nds == 2)
        #expect(abs(TireGuidance.awdTreadLimitMillimetres - 1.6) < 0.05)
    }

    @Test func theUnknownDrivetrainAdviceSaysSoOutLoud() async throws {
        let text = TireGuidance.adviceText(for: .fullSetUnlessWithinLimit, drivetrain: .notSure)
        #expect(text.hasPrefix("Drivetrain unknown"))
        #expect(text.contains("2/32"))
    }
}
