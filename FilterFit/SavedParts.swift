import Foundation
import SwiftUI

/// Rules for the Saved Parts Shelf: one entry per part per vehicle, how the
/// shelf is kept on the device, and how a Results card is matched to it. Kept
/// free of UI state so the rules can be tested directly.
enum SavedPartRules {
    static let storageKey = "savedParts.v1"

    /// Puts a part at the top of the shelf. A part already on the shelf for the
    /// same vehicle is not added again, so the shelf comes back unchanged.
    static func adding(_ part: SavedPart, to parts: [SavedPart]) -> [SavedPart] {
        guard !contains(part, in: parts) else { return parts }
        return [part] + parts
    }

    static func contains(_ part: SavedPart, in parts: [SavedPart]) -> Bool {
        parts.contains { $0.isSameItem(as: part) }
    }

    static func load(from defaults: UserDefaults) -> [SavedPart] {
        guard let data = defaults.data(forKey: storageKey) else { return [] }
        return (try? JSONDecoder().decode([SavedPart].self, from: data)) ?? []
    }

    static func save(_ parts: [SavedPart], to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(parts) else { return }
        defaults.set(data, forKey: storageKey)
    }
}

extension SavedPart {
    /// The same part for the same vehicle. The buy link is not part of the
    /// identity, so saving the same part again never adds a second entry.
    func isSameItem(as other: SavedPart) -> Bool {
        category == other.category
            && brand == other.brand
            && partNumber == other.partNumber
            && vehicle.id == other.vehicle.id
    }
}

extension AppModel {
    /// Saves a Results card to the shelf together with its affiliate link. Returns
    /// false when the card has no confirmed part number, or the part is already saved.
    @discardableResult
    func saveToShelf(_ recommendation: FilterRecommendation, category: FilterCategory, vehicle: VehicleSpec) -> Bool {
        guard let part = shelfPart(for: recommendation, category: category, vehicle: vehicle) else { return false }
        let updated = SavedPartRules.adding(part, to: savedParts)
        guard updated.count > savedParts.count else { return false }
        savedParts = updated
        return true
    }

    /// Whether a Results card is already on the shelf for this vehicle.
    func isOnShelf(_ recommendation: FilterRecommendation, category: FilterCategory, vehicle: VehicleSpec) -> Bool {
        guard let part = shelfPart(for: recommendation, category: category, vehicle: vehicle) else { return false }
        return SavedPartRules.contains(part, in: savedParts)
    }

    /// Removes rows from the shelf, as swiped in Settings.
    func removeFromShelf(at offsets: IndexSet) {
        savedParts.remove(atOffsets: offsets)
    }

    /// The shelf entry a Results card would make, or nil when the card is not a
    /// resolved part. Its buy link comes from the card's affiliate offer.
    private func shelfPart(for recommendation: FilterRecommendation, category: FilterCategory, vehicle: VehicleSpec) -> SavedPart? {
        guard !recommendation.isAdvisory, let partNumber = recommendation.filterModel else { return nil }
        let buy = recommendation.merchants.first { $0.isAffiliate }
        return SavedPart(
            category: category,
            brand: recommendation.brand,
            partNumber: partNumber,
            vehicle: vehicle,
            buyMerchant: buy?.merchant,
            buyURL: buy?.url
        )
    }
}
