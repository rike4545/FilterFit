import SwiftUI

struct RecentsView: View {
    @Environment(AppModel.self) private var model

    @State private var recordToEdit: LookupRecord?

    var body: some View {
        NavigationStack {
            List {
                if model.recentLookups.isEmpty {
                    ContentUnavailableView(
                        "No Recent Lookups",
                        systemImage: "clock",
                        description: Text("Run a lookup to see it here.")
                    )
                } else {
                    Section("Recent Lookups") {
                        ForEach(model.recentLookups) { record in
                            recentRow(record)
                        }
                        .onDelete { model.removeRecents(at: $0) }
                    }
                }
            }
            .pinnedBanner(screen: model.recentLookups.isEmpty ? "Recents (empty)" : "Recents")
            .trackScreen("Recents")
            .navigationTitle("Recents")
            .toolbar {
                if !model.recentLookups.isEmpty {
                    ToolbarItem(placement: .topBarLeading) { EditButton() }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            model.clearRecents()
                        } label: {
                            Label("Clear All", systemImage: "trash")
                        }
                    }
                }
            }
            .sheet(item: $recordToEdit) { record in
                VehicleEditorView(vehicle: record.vehicle) { updated in
                    model.updateRecentVehicle(record, with: updated)
                }
            }
        }
    }

    private func recentRow(_ record: LookupRecord) -> some View {
        NavigationLink {
            ResultsView(vehicle: record.vehicle, category: record.category)
        } label: {
            HStack(spacing: 14) {
                IconTile(systemImage: record.category.systemImage, tint: record.category.tint, size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(record.vehicle.displayName) • \(record.category.title)")
                        .font(.dyslexic(.headline))
                    Text(record.vehicle.detailLine)
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.secondary)
                    Text(record.timestamp, format: .relative(presentation: .named))
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, 2)
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                model.removeRecent(record)
            } label: {
                Label("Delete", systemImage: "trash")
            }

            Button {
                recordToEdit = record
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(AppColors.mainBlue)
        }
        .contextMenu {
            Button {
                model.saveToGarage(record.vehicle)
            } label: {
                Label("Save to Garage", systemImage: "bookmark")
            }
            Button {
                recordToEdit = record
            } label: {
                Label("Edit Vehicle", systemImage: "pencil")
            }
            Button(role: .destructive) {
                model.removeRecent(record)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
