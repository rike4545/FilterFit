//
//  DealsTests.swift
//  FilterFitTests
//
//  Covers the curated offers and the promo-code plumbing. A code is the part a
//  link cannot carry — if it is dropped anywhere between the catalogue and the
//  card, the discount silently does not happen — so these tests follow it the
//  whole way through.
//

import Foundation
import Testing
#if canImport(UIKit)
import UIKit
#endif
import SwiftUI
@testable import FilterFit

@MainActor
struct DealsTests {

    private func makeModel(_ suite: String) throws -> AppModel {
        let defaults = try #require(UserDefaults(suiteName: "FilterFitTests.\(suite)"))
        defaults.removePersistentDomain(forName: "FilterFitTests.\(suite)")
        return AppModel(defaults: defaults)
    }

    private func vehicle() -> VehicleSpec {
        VehicleSpec.make(year: 2019, make: "Toyota", model: "Camry", trim: "LE", engine: "2.5L I4")
    }

    // MARK: The SimpleTire offer

    @Test func simpleTireOfferCarriesItsCodeAndDiscount() async throws {
        let model = try makeModel("deals.simpletire")
        let deal = try #require(
            model.curatedDeals().first { $0.merchant == "SimpleTire" },
            "the SimpleTire offer should be curated"
        )

        #expect(deal.promoCode == "BRYAN12")
        #expect(deal.title.contains("12%"))
        #expect(deal.category == .tires)
        #expect(deal.url == ExternalLinks.simpleTire)
        // The note has to name the code too: it is what the user types.
        #expect(deal.note.contains("BRYAN12"))
        // Not an Amazon placement, so it must not claim the Amazon-first slot.
        #expect(deal.isAmazonFirst == false)
    }

    @Test func theSimpleTireLinkIsThePlainStorefront() async throws {
        // The code attributes the sale, so the URL carries no tracking
        // parameters that could be stripped or go stale.
        let url = try #require(URLComponents(url: ExternalLinks.simpleTire, resolvingAgainstBaseURL: false))
        #expect(url.host?.contains("simpletire.com") == true)
        #expect(url.queryItems == nil)
    }

    @Test func simpleTireAlsoAppearsWhereTiresAreShopped() async throws {
        let model = try makeModel("deals.tiresources")
        let sources = model.categoryLookupSources(for: vehicle(), category: .tires)
        let simple = try #require(
            sources.first { $0.url == ExternalLinks.simpleTire },
            "a tire shopper should see the SimpleTire offer in the tire sources"
        )
        #expect(simple.title.contains("BRYAN12"))
        // And the subtitle has to say the link does not apply it.
        #expect(simple.subtitle.localizedCaseInsensitiveContains("checkout"))
    }

    // MARK: The discount codes and deals link

    @Test func discountCodesOfferIsCuratedWithTheGivenLink() async throws {
        let model = try makeModel("deals.discountcodes")
        let deal = try #require(
            model.curatedDeals().first { $0.url == ExternalLinks.teslaFiLinks },
            "the discount codes and deals offer should be curated"
        )
        #expect(deal.url.absoluteString == "https://linktr.ee/teslafi")
        // The visible copy describes the offer and never names the site behind the link.
        #expect(deal.title.localizedCaseInsensitiveContains("discount codes"))
        #expect(deal.title.localizedCaseInsensitiveContains("deals"))
        for text in [deal.title, deal.merchant, deal.note] {
            #expect(!text.localizedCaseInsensitiveContains("teslafi"))
        }
        // No code on this one, so the card must not render an empty chip.
        #expect(deal.promoCode == nil)
    }

    // MARK: Promo-code plumbing

    @Test func offersWithoutACodeHaveNone() async throws {
        let model = try makeModel("deals.nocode")
        let coded = model.curatedDeals().filter { $0.promoCode != nil }
        #expect(coded.count == 1, "only SimpleTire carries a code today")
        #expect(coded.first?.promoCode == "BRYAN12")
    }

    @Test func savingADealKeepsItsCode() async throws {
        // The Save button round-trips a deal through saveDeal. Before promoCode
        // was threaded through it, saving the SimpleTire offer lost the code.
        let model = try makeModel("deals.save")
        let original = try #require(model.curatedDeals().first { $0.merchant == "SimpleTire" })

        model.saveDeal(
            title: original.title,
            category: original.category,
            merchant: original.merchant,
            url: original.url,
            note: original.note,
            promoCode: original.promoCode
        )

        let saved = try #require(model.savedDeals.first)
        #expect(saved.promoCode == "BRYAN12")
        #expect(saved.url == ExternalLinks.simpleTire)
    }

    @Test func savingWithoutACodeStillWorks() async throws {
        let model = try makeModel("deals.savenocode")
        model.saveDeal(
            title: "Something",
            category: nil,
            merchant: "Example",
            url: URL(string: "https://example.com")!,
            note: "note"
        )
        #expect(model.savedDeals.first?.promoCode == nil)
    }

    @Test func amazonOffersStillSortFirst() async throws {
        // Adding two non-Amazon offers must not disturb the ordering contract.
        let model = try makeModel("deals.order")
        let featured = model.featuredDeals()
        let firstNonAmazon = featured.firstIndex { !$0.isAmazonFirst } ?? featured.count
        let lastAmazon = featured.lastIndex { $0.isAmazonFirst } ?? -1
        #expect(lastAmazon < firstNonAmazon, "every Amazon offer should precede every other")
        #expect(featured.contains { $0.merchant == "SimpleTire" })
        #expect(featured.contains { $0.url == ExternalLinks.teslaFiLinks })
    }

    @Test func featuredDealsStayDeduplicatedByLink() async throws {
        let model = try makeModel("deals.dedupe")
        model.saveDeal(
            title: "12% Off Tires at SimpleTire",
            category: .tires,
            merchant: "SimpleTire",
            url: ExternalLinks.simpleTire,
            note: "Code BRYAN12 at checkout",
            promoCode: "BRYAN12"
        )
        let matches = model.featuredDeals().filter { $0.url == ExternalLinks.simpleTire }
        #expect(matches.count == 1, "the curated and saved copies should collapse to one")
    }

    // MARK: Category tints

    #if canImport(UIKit)
    /// Resolves a colour for one appearance, so these assertions are about the
    /// actual rendered values rather than `Color` identity — two dynamic
    /// colours comparing equal or not is an implementation detail, the resolved
    /// channels are the thing that reaches the screen.
    private func rgb(_ color: Color, dark: Bool) -> [CGFloat] {
        let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        let resolved = UIColor(color).resolvedColor(with: traits)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b, a].map { ($0 * 1000).rounded() / 1000 }
    }

    @Test func everyCategoryHasItsOwnTintInBothAppearances() async throws {
        // The point of the tints is telling categories apart, so two sharing a
        // colour would defeat them — in either theme.
        for dark in [false, true] {
            let resolved = FilterCategory.allCases.map { rgb(AppColors.categoryTint($0), dark: dark) }
            #expect(
                Set(resolved.map(\.description)).count == FilterCategory.allCases.count,
                "tints should be distinct in \(dark ? "dark" : "light") mode"
            )
        }
    }

    @Test func everyCategoryTintChangesBetweenLightAndDark() async throws {
        // A tint that resolves identically in both themes is one that was never
        // given a dark variant.
        for category in FilterCategory.allCases {
            let tint = AppColors.categoryTint(category)
            #expect(
                rgb(tint, dark: false) != rgb(tint, dark: true),
                "\(category.rawValue) should lift in dark mode"
            )
        }
    }

    @Test func theSemanticSurfacesInvertBetweenLightAndDark() async throws {
        // These were fixed light-mode literals, so dark mode showed near-white
        // panels with near-black text. Text should go light as the page goes
        // dark, and the card should stay distinguishable from the page in both.
        let textLight = rgb(AppColors.textPrimary, dark: false)
        let textDark = rgb(AppColors.textPrimary, dark: true)
        #expect(textLight[0] < 0.5, "primary text should be dark on a light page")
        #expect(textDark[0] > 0.5, "primary text should be light on a dark page")

        let pageLight = rgb(AppColors.pageBackground, dark: false)
        let pageDark = rgb(AppColors.pageBackground, dark: true)
        #expect(pageLight[0] > 0.5)
        #expect(pageDark[0] < 0.5)

        for dark in [false, true] {
            let page = rgb(AppColors.pageBackground, dark: dark)
            let card = rgb(AppColors.cardSoft, dark: dark)
            #expect(page != card, "the card has to read as raised off the page in \(dark ? "dark" : "light")")
        }
    }
    #endif
}
