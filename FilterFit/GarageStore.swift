import Foundation

struct GarageStore: Codable {
    private(set) var vehicles: [VehicleSpec] = []

    mutating func add(_ v: VehicleSpec) {
        if !vehicles.contains(v) {
            vehicles.insert(v, at: 0)
        }
    }

    mutating func remove(_ v: VehicleSpec) {
        vehicles.removeAll { $0.id == v.id }
    }

    mutating func remove(at offsets: IndexSet) {
        vehicles.remove(atOffsets: offsets)
    }

    /// Replaces `original` with `updated` in place. If the edit collides with
    /// another existing entry, the original is simply removed to avoid duplicates.
    mutating func update(_ original: VehicleSpec, with updated: VehicleSpec) {
        guard let index = vehicles.firstIndex(where: { $0.id == original.id }) else {
            add(updated)
            return
        }
        if vehicles.contains(where: { $0.id == updated.id && $0.id != original.id }) {
            vehicles.remove(at: index)
        } else {
            vehicles[index] = updated
        }
    }

    // MARK: Persistence
    static func load() -> GarageStore {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else {
            return GarageStore()
        }
        do {
            return try JSONDecoder().decode(GarageStore.self, from: data)
        } catch {
            return GarageStore()
        }
    }

    func persist() {
        do {
            let data = try JSONEncoder().encode(self)
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        } catch {
            // ignore in MVP
        }
    }

    private static let storageKey = "garage_store_v1"
}
