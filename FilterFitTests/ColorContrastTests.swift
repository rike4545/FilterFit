//
//  ColorContrastTests.swift
//  FilterFitTests
//
//  Guards the two defects the dark-mode change introduced, both of which are
//  invisible to a compiler and easy to reintroduce:
//
//    1. A surface pinned to white while its text comes from an adaptive token,
//       which in Dark mode is near-white type on a white card.
//    2. An accent used as a button fill under a fixed white label. The dark
//       variants are lighter than the light ones, so white fell to 3.2:1 on
//       mainBlue and 2.0:1 on teal — and teal and amber were already failing
//       in light mode at 3.1:1 and 2.0:1.
//
//  These assert measured contrast rather than specific colour values, so
//  retuning the palette is free as long as it stays legible.
//

import Foundation
import Testing
#if canImport(UIKit)
import UIKit
#endif
import SwiftUI
@testable import FilterFit

#if canImport(UIKit)
@MainActor
struct ColorContrastTests {

    /// WCAG 2.1 relative luminance of a colour as it resolves for one
    /// appearance.
    private func luminance(_ color: Color, dark: Bool) -> Double {
        let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        let resolved = UIColor(color).resolvedColor(with: traits)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
        func channel(_ c: CGFloat) -> Double {
            let v = Double(c)
            return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
    }

    /// WCAG contrast ratio between two colours in one appearance.
    private func contrast(_ a: Color, _ b: Color, dark: Bool) -> Double {
        let la = luminance(a, dark: dark), lb = luminance(b, dark: dark)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /// Every accent this app puts behind a label, as a button fill.
    private var accentFills: [(name: String, color: Color)] {
        [
            ("mainBlue", AppColors.mainBlue),
            ("mainBlueSoft", AppColors.mainBlueSoft),
            ("teal", AppColors.teal),
            ("amber", AppColors.amber),
            ("successGreen", AppColors.successGreen),
            ("warningOrange", AppColors.warningOrange),
            ("resultsGreen", AppColors.resultsGreen)
        ] + FilterCategory.allCases.map {
            ("tint.\($0.rawValue)", AppColors.categoryTint($0))
        }
    }

    // MARK: Derived label contrast

    @Test func everyAccentFillClearsAAWithItsDerivedLabel() async throws {
        for (name, fill) in accentFills {
            for dark in [false, true] {
                let ratio = contrast(fill, AppColors.foreground(on: fill), dark: dark)
                #expect(
                    ratio >= 4.5,
                    "\(name) in \(dark ? "dark" : "light") is only \(String(format: "%.2f", ratio)):1"
                )
            }
        }
    }

    @Test func aFixedWhiteLabelWouldFailOnMostOfThem() async throws {
        // Documents why the derived label exists rather than a constant. If
        // this ever stops failing the palette changed, not the rule.
        var failing: [String] = []
        for (name, fill) in accentFills {
            for dark in [false, true] where contrast(fill, .white, dark: dark) < 4.5 {
                failing.append("\(name)/\(dark ? "dark" : "light")")
            }
        }
        #expect(!failing.isEmpty, "a fixed white label should still be the wrong default")
    }

    @Test func theDerivedLabelIsAlwaysBlackOrWhite() async throws {
        for (_, fill) in accentFills {
            for dark in [false, true] {
                let l = luminance(AppColors.foreground(on: fill), dark: dark)
                #expect(l < 0.01 || l > 0.99, "the label should be black or white, not a tint")
            }
        }
    }

    @Test func theDerivedLabelBeatsBothConstants() async throws {
        // Picking per fill must never be worse than committing to one colour.
        for (name, fill) in accentFills {
            for dark in [false, true] {
                let derived = contrast(fill, AppColors.foreground(on: fill), dark: dark)
                let asWhite = contrast(fill, .white, dark: dark)
                let asBlack = contrast(fill, .black, dark: dark)
                #expect(
                    derived >= max(asWhite, asBlack) - 0.001,
                    "\(name)/\(dark ? "dark" : "light"): derived \(derived) < best constant"
                )
            }
        }
    }

    @Test func aUserChosenCardColourGetsALegibleLabel() async throws {
        // The Appearance screen's card is an arbitrary hex — white by default
        // and in every preset — so its text has to come from the colour itself.
        for hex in ["#FFFFFF", "#000000", "#16233B", "#F2F4F8", "#808080"] {
            let card = AppColorPreference.color(from: hex)
            for dark in [false, true] {
                let ratio = contrast(card, AppColors.foreground(on: card), dark: dark)
                #expect(ratio >= 4.5, "\(hex) in \(dark ? "dark" : "light") is \(ratio):1")
            }
        }
    }

    // MARK: Adaptive surfaces

    @Test func textOnTheCardSurfaceIsLegibleInBothAppearances() async throws {
        // The regression was a card pinned to white under adaptive text. Both
        // have to move together.
        for dark in [false, true] {
            #expect(
                contrast(AppColors.cardSoft, AppColors.textPrimary, dark: dark) >= 4.5,
                "textPrimary on cardSoft fails in \(dark ? "dark" : "light")"
            )
            #expect(
                contrast(AppColors.cardSoft, AppColors.textSecondary, dark: dark) >= 3.0,
                "textSecondary on cardSoft fails in \(dark ? "dark" : "light")"
            )
        }
    }

    @Test func textOnThePageBackgroundIsLegibleInBothAppearances() async throws {
        for dark in [false, true] {
            #expect(contrast(AppColors.pageBackground, AppColors.textPrimary, dark: dark) >= 4.5)
            #expect(contrast(AppColors.pageBackground, AppColors.textSecondary, dark: dark) >= 3.0)
        }
    }

    @Test func theFixedWhiteTokenWouldStillFailUnderAdaptiveText() async throws {
        // AppColors.white is legitimate on the saturated brand panels, where
        // the text is also fixed white. It is not a card surface, and this
        // records why: adaptive text on it breaks in Dark mode.
        #expect(contrast(AppColors.white, AppColors.textPrimary, dark: true) < 4.5)
        // cardSoft is the token those surfaces were moved to.
        #expect(contrast(AppColors.cardSoft, AppColors.textPrimary, dark: true) >= 4.5)
    }
}
#endif
