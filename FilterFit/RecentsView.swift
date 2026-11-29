import SwiftUI

struct RecentsView: View {
    @Environment(AppModel.self) private var model

    @State private var recordToEdit: LookupRecord?
    /// Set by `firstRunAdTimer` 15 seconds after this screen opens; gates the empty-state ad.
    @State private var firstRunAdDue = false

    /// Keep the first few history items uninterrupted; one clearly labeled
    /// native ad follows them, with any remaining history below it.
    private static let lookupsBeforeAd = 4

    var body: some View {
        NavigationStack {
            List {
                if model.recentLookups.isEmpty {
                    ContentUnavailableView(
                        "No Recent Lookups",
                        systemImage: "clock",
                        description: Text("Run a lookup to see it here.")
                    )

                    // First-run empty state: the ad appears once the screen has been open 15 seconds.
                    if firstRunAdDue {
                        Section {
                            AdNativeCard(adUnitID: AdsManager.AdUnit.native, screen: "Recents (empty)")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                        }
                    }
                } else {
                    Section("Recent Lookups") {
                        ForEach(Array(model.recentLookups.prefix(Self.lookupsBeforeAd))) { record in
                            recentRow(record)
                        }
                        .onDelete { model.removeRecents(at: $0) }
                    }

                    Section {
                        AdNativeCard(adUnitID: AdsManager.AdUnit.native, screen: "Recents")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    } // No header: the card has its own "Ad" badge, and a header would show alone whenever no ad has loaded.

                    if model.recentLookups.count > Self.lookupsBeforeAd {
                        Section("More Recent Lookups") {
                            ForEach(Array(model.recentLookups.dropFirst(Self.lookupsBeforeAd))) { record in
                                recentRow(record)
                            }
                            .onDelete { offsets in
                                model.removeRecents(at: IndexSet(offsets.map { $0 + Self.lookupsBeforeAd }))
                            }
                        }
                    }
                }
            }
            .trackScreen("Recents")
            .firstRunAdTimer($firstRunAdDue)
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
            VStack(alignment: .leading, spacing: 4) {
                Text("\(record.vehicle.displayName) • \(record.category.title)")
                    .font(.dyslexic(.headline))
                Text(record.vehicle.detailLine)
                    .font(.dyslexic(.subheadline))
                    .foregroundStyle(.secondary)
            }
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
