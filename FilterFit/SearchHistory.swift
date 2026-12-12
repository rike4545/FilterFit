import Foundation
import SwiftUI

/// A label a person can put on a search: Work, Project, Personal, or a name
/// they type.
enum SearchLabel: Codable, Hashable, Sendable {
    case work
    case project
    case personal
    case custom(String)

    /// The label as shown in lists and menus. A typed name appears as typed.
    var text: Text {
        switch self {
        case .work:
            return Text("Work")
        case .project:
            return Text("Project")
        case .personal:
            return Text("Personal")
        case .custom(let name):
            return Text(verbatim: name)
        }
    }

    /// The typed name of a custom label. Used when searching.
    var customName: String? {
        if case .custom(let name) = self { return name }
        return nil
    }

    /// A custom label from typed text: trimmed and capped at 24 characters.
    /// Returns nil when nothing is left.
    static func fromTyped(_ raw: String) -> SearchLabel? {
        let name = String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        return name.isEmpty ? nil : .custom(name)
    }
}

/// Rules for the search history: which searches are kept, how a new lookup is
/// recorded, and how the list is filtered. Kept free of UI state so the rules
/// can be tested directly.
enum SearchHistory {
    /// How many unsaved searches are kept. Saved searches are never trimmed.
    static let recentLimit = 25

    static let storageKey = "searchHistory.v1"

    /// Records a lookup at the top of the list. A search for the same vehicle and
    /// category replaces the older entry, and keeps its saved state and label.
    static func recording(_ record: LookupRecord, in records: [LookupRecord]) -> [LookupRecord] {
        let previous = records.first { isSameSearch($0, record) }
        var entry = record
        entry.label = record.label ?? previous?.label
        entry.isPinned = record.isPinned || previous?.isPinned == true || entry.label != nil
        let others = records.filter { !isSameSearch($0, record) }
        return trimmed([entry] + others)
    }

    /// Keeps every saved search, and only the newest `recentLimit` unsaved ones.
    static func trimmed(_ records: [LookupRecord]) -> [LookupRecord] {
        var unsavedKept = 0
        return records.filter { record in
            if record.isPinned { return true }
            unsavedKept += 1
            return unsavedKept <= recentLimit
        }
    }

    /// Edits a search in place. If the new vehicle and category match other
    /// entries, those entries are folded into this one, so no two entries match.
    static func edited(
        _ records: [LookupRecord],
        id: UUID,
        vehicle: VehicleSpec,
        category: FilterCategory,
        label: SearchLabel?,
        at date: Date = .now
    ) -> [LookupRecord] {
        guard let original = records.first(where: { $0.id == id }) else { return records }
        let twins = records.filter { $0.id != id && $0.vehicle.id == vehicle.id && $0.category == category }
        let twinIDs = Set(twins.map(\.id))
        let pinned = label != nil || original.isPinned || twins.contains { $0.isPinned }
        return records.compactMap { record in
            if record.id == id {
                return LookupRecord(
                    id: id,
                    timestamp: date,
                    vehicle: vehicle,
                    category: category,
                    resultCount: record.resultCount,
                    isPinned: pinned,
                    label: label
                )
            }
            return twinIDs.contains(record.id) ? nil : record
        }
    }

    /// The saved or recent search for a vehicle and category. A search is unique
    /// by vehicle and category, so there is at most one.
    static func search(for vehicle: VehicleSpec, category: FilterCategory, in records: [LookupRecord]) -> LookupRecord? {
        records.first { $0.vehicle.id == vehicle.id && $0.category == category }
    }

    /// Sets or removes the label on one search. A label keeps the search, so a
    /// labelled search is saved and trimming never drops it.
    static func labeled(_ records: [LookupRecord], id: UUID, label: SearchLabel?) -> [LookupRecord] {
        records.map { record -> LookupRecord in
            guard record.id == id else { return record }
            var updated = record
            updated.label = label
            if label != nil { updated.isPinned = true }
            return updated
        }
    }

    /// Keeps the rows that match the search text, category, label and saved state.
    static func filtered(
        _ records: [LookupRecord],
        query: String,
        category: FilterCategory?,
        label: SearchLabel?,
        savedOnly: Bool
    ) -> [LookupRecord] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return records.filter { record in
            if savedOnly && !record.isPinned { return false }
            if let category, record.category != category { return false }
            if let label, record.label != label { return false }
            guard !needle.isEmpty else { return true }
            let text = [
                record.vehicle.displayName,
                record.vehicle.detailLine,
                record.category.title,
                record.label?.customName ?? ""
            ].joined(separator: " ")
            return text.localizedCaseInsensitiveContains(needle)
        }
    }

    // MARK: Persistence

    static func load(from defaults: UserDefaults) -> [LookupRecord] {
        guard let data = defaults.data(forKey: storageKey) else { return [] }
        return (try? JSONDecoder().decode([LookupRecord].self, from: data)) ?? []
    }

    static func save(_ records: [LookupRecord], to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        defaults.set(data, forKey: storageKey)
    }

    private static func isSameSearch(_ a: LookupRecord, _ b: LookupRecord) -> Bool {
        a.vehicle.id == b.vehicle.id && a.category == b.category
    }
}
