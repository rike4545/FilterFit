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
                        ForEach(model.recentLookups) { r in
                            NavigationLink {
                                ResultsView(vehicle: r.vehicle, category: r.category)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(r.vehicle.displayName) • \(r.category.title)")
                                        .font(.dyslexic(.headline))
                                    Text(r.vehicle.detailLine)
                                        .font(.dyslexic(.subheadline))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    model.removeRecent(r)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }

                                Button {
                                    recordToEdit = r
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                            .contextMenu {
                                Button {
                                    model.saveToGarage(r.vehicle)
                                } label: {
                                    Label("Save to Garage", systemImage: "bookmark")
                                }
                                Button {
                                    recordToEdit = r
                                } label: {
                                    Label("Edit Vehicle", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    model.removeRecent(r)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                        .onDelete { model.removeRecents(at: $0) }
                    }
                }
            }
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
}
