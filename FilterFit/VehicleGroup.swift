import Foundation
import SwiftUI

/// The group a garage vehicle belongs to for reminders: Work, Personal, or a name the
/// person types. Settings > Notifications chooses which group gets reminders. The
/// choices match the search labels in Recents, without Project.
enum VehicleGroup: Codable, Hashable, Sendable {
    case work
    case personal
    case custom(String)

    /// The group as shown in menus. A typed name appears as typed.
    var text: Text {
        switch self {
        case .work:
            return Text("Work")
        case .personal:
            return Text("Personal")
        case .custom(let name):
            return Text(verbatim: name)
        }
    }

    /// The typed name of a custom group, or nil for Work and Personal.
    var customName: String? {
        if case .custom(let name) = self { return name }
        return nil
    }

    /// A custom group from typed text: trimmed and capped at 24 characters.
    /// Returns nil when nothing is left.
    static func fromTyped(_ raw: String) -> VehicleGroup? {
        let name = String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        return name.isEmpty ? nil : .custom(name)
    }

    /// Whether this group is the one chosen. Custom names match without regard to
    /// case, so "farm" finds a vehicle grouped as "Farm".
    func matches(_ other: VehicleGroup) -> Bool {
        switch (self, other) {
        case (.work, .work), (.personal, .personal):
            return true
        case let (.custom(mine), .custom(theirs)):
            return mine.localizedCaseInsensitiveCompare(theirs) == .orderedSame
        default:
            return false
        }
    }

    /// Settings keeps the chosen group as text: "work", "personal", or "custom:" and the name.
    var storageValue: String {
        switch self {
        case .work:
            return "work"
        case .personal:
            return "personal"
        case .custom(let name):
            return "custom:" + name
        }
    }

    /// Reads `storageValue`. Empty or unknown text returns nil, which means no group.
    init?(storageValue: String) {
        switch storageValue {
        case "work":
            self = .work
        case "personal":
            self = .personal
        default:
            let prefix = "custom:"
            guard storageValue.hasPrefix(prefix),
                  let group = VehicleGroup.fromTyped(String(storageValue.dropFirst(prefix.count))) else {
                return nil
            }
            self = group
        }
    }
}

/// The group choices: Work, Personal, a typed name, and clearing the group. The vehicle
/// profile and Settings both use this menu, so they offer the same choices.
struct VehicleGroupMenu: View {
    /// The current group, or nil. Its name is the menu label when one is set.
    let current: VehicleGroup?
    /// The item that clears the group, such as "No Group" or "All vehicles".
    let clearTitle: LocalizedStringKey
    /// Called with the chosen group, or nil to clear it.
    let onPick: (VehicleGroup?) -> Void
    /// Called for "Custom…", so the screen can show the name prompt.
    let onCustom: () -> Void

    var body: some View {
        Menu {
            Button("Work") { onPick(.work) }
            Button("Personal") { onPick(.personal) }
            Button("Custom…", action: onCustom)
            Divider()
            Button(clearTitle) { onPick(nil) }
        } label: {
            current?.text ?? Text(clearTitle)
        }
    }
}

extension View {
    /// The "Custom Label" prompt for a vehicle group. Save passes the typed name on, or
    /// nil when the name is empty, which clears the group.
    func vehicleGroupPrompt(
        isPresented: Binding<Bool>,
        name: Binding<String>,
        onSave: @escaping (VehicleGroup?) -> Void
    ) -> some View {
        alert("Custom Label", isPresented: isPresented) {
            TextField("Label name", text: name)
            Button("Save") { onSave(VehicleGroup.fromTyped(name.wrappedValue)) }
            Button("Cancel", role: .cancel) {}
        }
    }
}
