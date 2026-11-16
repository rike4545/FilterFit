import Foundation
import StoreKit

/// The one-time "Remove Ads" purchase. The product ID must match the
/// non-consumable product created in App Store Connect.
enum AdRemoval {
    static let productID = "Me.FilterFit.RemoveAds"

    /// Whether to show the remove-ads prompt. It is offered once, to someone who
    /// turned off tracking while ads are still running (so the ads they see are
    /// not personalised), and only when the product can actually be bought.
    static func shouldOfferPrompt(
        trackingDenied: Bool,
        adsAreRunning: Bool,
        alreadyOffered: Bool,
        isAdFree: Bool,
        productAvailable: Bool
    ) -> Bool {
        trackingDenied && adsAreRunning && !alreadyOffered && !isAdFree && productAvailable
    }
}

/// Holds the remove-ads product and whether this Apple ID already owns it.
@MainActor
@Observable
final class AdRemovalStore {
    static let shared = AdRemovalStore()

    private(set) var product: Product?
    private(set) var isAdFree = false
    private var updatesTask: Task<Void, Never>?

    private init() {}

    /// Loads the product and the current entitlement. Safe to call on every launch.
    func load() async {
        if updatesTask == nil {
            updatesTask = listenForUpdates()
        }
        do {
            product = try await Product.products(for: [AdRemoval.productID]).first
        } catch {
            print("Remove-ads product failed to load: \(error.localizedDescription)")
        }
        await refreshEntitlement()
    }

    /// Starts the purchase. Returns true when ads are now removed.
    func purchase() async -> Bool {
        guard let product else { return false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else { return false }
                await transaction.finish()
                await refreshEntitlement()
                if isAdFree { AppEvents.removeAdsPurchased() }
                return isAdFree
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            print("Remove-ads purchase failed: \(error.localizedDescription)")
            return false
        }
    }

    /// Restores earlier purchases. App Review expects this control for any
    /// non-consumable purchase.
    func restore() async {
        do {
            try await AppStore.sync()
        } catch {
            print("Restore purchases failed: \(error.localizedDescription)")
        }
        await refreshEntitlement()
    }

    private func refreshEntitlement() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == AdRemoval.productID,
               transaction.revocationDate == nil {
                owned = true
            }
        }
        isAdFree = owned
    }

    /// Finishes transactions that arrive outside a purchase, such as a purchase
    /// made on another device, and keeps the entitlement current.
    private func listenForUpdates() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await self?.refreshEntitlement()
            }
        }
    }
}
