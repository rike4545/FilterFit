import SwiftUI

/// A search's label as a small chip. Shown on its Recents row and on the
/// Results screen, so both look the same.
struct SearchLabelChip: View {
    let label: SearchLabel

    var body: some View {
        label.text
            .font(.dyslexic(.caption).weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(AppColors.mainBlue.opacity(0.12), in: Capsule())
            .foregroundStyle(AppColors.mainBlue)
    }
}

/// The label choices: Work, Project, Personal, a typed name, and removing the
/// label. Recents and Results both use this menu, so they offer the same choices.
struct SearchLabelMenu: View {
    /// The search's current label. "No Label" is offered only when there is one.
    let current: SearchLabel?
    /// Called with the chosen label, or nil to remove it.
    let onPick: (SearchLabel?) -> Void
    /// Called for "Custom…", so the screen can show the name prompt.
    let onCustom: () -> Void

    var body: some View {
        Menu {
            Button("Work") { onPick(.work) }
            Button("Project") { onPick(.project) }
            Button("Personal") { onPick(.personal) }
            Button("Custom…", action: onCustom)
            if current != nil {
                Divider()
                Button("No Label", role: .destructive) { onPick(nil) }
            }
        } label: {
            Label("Label", systemImage: "tag")
        }
    }
}

extension View {
    /// The "Custom Label" prompt. Save passes the typed name on as a label, or
    /// nil when the name is empty, which removes the label.
    func customLabelPrompt(
        isPresented: Binding<Bool>,
        name: Binding<String>,
        onSave: @escaping (SearchLabel?) -> Void
    ) -> some View {
        alert("Custom Label", isPresented: isPresented) {
            TextField("Label name", text: name)
            Button("Save") { onSave(SearchLabel.fromTyped(name.wrappedValue)) }
            Button("Cancel", role: .cancel) {}
        }
    }
}
