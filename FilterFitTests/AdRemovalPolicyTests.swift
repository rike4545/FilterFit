//
//  AdRemovalPolicyTests.swift
//  FilterFitTests
//
//  The remove-ads prompt should appear once, and only when tracking was turned
//  off while ads are still running and the product can be bought.
//

import Testing
@testable import FilterFit

struct AdRemovalPolicyTests {

    @Test func offersOnceWhenTrackingIsOffAndAdsAreRunning() async throws {
        #expect(AdRemoval.shouldOfferPrompt(
            trackingDenied: true,
            adsAreRunning: true,
            alreadyOffered: false,
            isAdFree: false,
            productAvailable: true
        ))
    }

    @Test func staysQuietWhenTrackingIsAllowedOrAdsAreOff() async throws {
        #expect(!AdRemoval.shouldOfferPrompt(
            trackingDenied: false,
            adsAreRunning: true,
            alreadyOffered: false,
            isAdFree: false,
            productAvailable: true
        ))
        #expect(!AdRemoval.shouldOfferPrompt(
            trackingDenied: true,
            adsAreRunning: false,
            alreadyOffered: false,
            isAdFree: false,
            productAvailable: true
        ))
    }

    @Test func neverOffersWithoutAPurchasableProduct() async throws {
        #expect(!AdRemoval.shouldOfferPrompt(
            trackingDenied: true,
            adsAreRunning: true,
            alreadyOffered: false,
            isAdFree: false,
            productAvailable: false
        ))
    }

    @Test func doesNotRepeatOrOfferToBuyersAgain() async throws {
        #expect(!AdRemoval.shouldOfferPrompt(
            trackingDenied: true,
            adsAreRunning: true,
            alreadyOffered: true,
            isAdFree: false,
            productAvailable: true
        ))
        #expect(!AdRemoval.shouldOfferPrompt(
            trackingDenied: true,
            adsAreRunning: true,
            alreadyOffered: false,
            isAdFree: true,
            productAvailable: true
        ))
    }
}
