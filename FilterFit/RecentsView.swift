import SwiftUI

/// Recent and saved searches. Saved searches are kept until removed, and recent
/// ones are trimmed to the limit in `SearchHistory`. Each search can carry a
/// label, and the list filters by text, category, label and saved state.
struct RecentsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.editMode) private var editMode

    @State private var query = ""
    @State private var categoryFilter: FilterCategory?
    @State private var labelFilter: SearchLabel?
    @State private var savedOnly = false
    @State private var selection = Set<UUID>()
    @State private var editingRecord: LookupRecord?
    @State private var isAddingSearch = false
    @State private var confirmingDelete = false
    @State private var confirmingClear = false
    @State private var customLabelRecord: LookupRecord?
    @State private var customLabelText = ""

    private var visible: [LookupRecord] {
        SearchHistory.filtered(
            model.recentLookups,
            query: query,
            category: categoryFilter,
            label: labelFilter,
            savedOnly: savedOnly
        )
    }

    private var savedRows: [LookupRecord] { visible.filter(\.isPinned) }
    private var recentRows: [LookupRecord] { visible.filter { !$0.isPinned } }

    private var isFiltering: Bool {
        !query.isEmpty || categoryFilter != nil || labelFilter != nil || savedOnly
    }

    private var isEditing: Bool { editMode?.wrappedValue.isEditing == true }

    /// Custom labels already in use, so they can be filtered by name.
    private var customLabels: [SearchLabel] {
        let names = Set(model.recentLookups.compactMap { $0.label?.customName })
        return names.sorted().map { SearchLabel.custom($0) }
    }

    var body: some View {
        NavigationStack {
            List(selection: $selection) {
                if model.recentLookups.isEmpty {
                    ContentUnavailableView(
                        "No Recent Lookups",
                        systemImage: "clock",
                        description: Text("Run a lookup to see it here.")
                    )
                } else if visible.isEmpty {
                    ContentUnavailableView(
                        "No Matching Searches",
                        systemImage: "magnifyingglass",
                        description: Text("Try a different search or filter.")
                    )
                } else {
                    if !savedRows.isEmpty {
                        Section("Saved") {
                            ForEach(savedRows) { recentRow($0) }
                        }
                    }
                    if !recentRows.isEmpty {
                        Section("Recent") {
                            ForEach(recentRows) { recentRow($0) }
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: "Search saved and recent searches")
            .pinnedBanner(screen: model.recentLookups.isEmpty ? "Recents (empty)" : "Recents")
            .trackScreen("Recents")
            .navigationTitle("Recents")
            .toolbar { toolbarContent }
            .confirmationDialog(
                "Delete \(selection.count) searches?",
                isPresented: $confirmingDelete,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    model.removeRecents(ids: selection)
                    selection.removeAll()
                    editMode?.wrappedValue = .inactive
                }
            }
            .confirmationDialog(
                "Clear recent searches?",
                isPresented: $confirmingClear,
                titleVisibility: .visible
            ) {
                Button("Clear Recents", role: .destructive) {
                    model.clearRecents()
                }
            } message: {
                Text("Saved searches are kept.")
            }
            .alert(
                "Custom Label",
                isPresented: Binding(
                    get: { customLabelRecord != nil },
                    set: { if !$0 { customLabelRecord = nil } }
                )
            ) {
                TextField("Label name", text: $customLabelText)
                Button("Save") {
                    if let record = customLabelRecord {
                        model.setLabel(SearchLabel.fromTyped(customLabelText), for: record)
                    }
                    customLabelRecord = nil
                }
                Button("Cancel", role: .cancel) {
                    customLabelRecord = nil
                }
            }
            .sheet(item: $editingRecord) { record in
                SearchEditorView(record: record)
            }
            .sheet(isPresented: $isAddingSearch) {
                SearchEditorView(record: nil)
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if !model.recentLookups.isEmpty {
            ToolbarItem(placement: .topBarLeading) { EditButton() }
            ToolbarItem(placement: .topBarTrailing) { filterMenu }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                isAddingSearch = true
            } label: {
                Label("New Search", systemImage: "plus")
            }
        }
        if isEditing {
            ToolbarItemGroup(placement: .bottomBar) {
                Button(role: .destructive) {
                    confirmingDelete = true
                } label: {
                    Label("Delete (\(selection.count))", systemImage: "trash")
                }
                .disabled(selection.isEmpty)
            }
        }
    }

    private var filterMenu: some View {
        Menu {
            Toggle("Saved only", isOn: $savedOnly)

            Picker("Category", selection: $categoryFilter) {
                Text("All Categories").tag(FilterCategory?.none)
                ForEach(FilterCategory.allCases) { category in
                    Text(category.title).tag(FilterCategory?.some(category))
                }
            }

            Menu("Label") {
                Button("All Labels") { labelFilter = nil }
                Button("Work") { labelFilter = .work }
                Button("Project") { labelFilter = .project }
                Button("Personal") { labelFilter = .personal }
                ForEach(customLabels, id: \.self) { label in
                    Button {
                        labelFilter = label
                    } label: {
                        label.text
                    }
                }
            }

            Divider()

            Button(role: .destructive) {
                confirmingClear = true
            } label: {
                Label("Clear Recents", systemImage: "trash")
            }
            .disabled(!model.recentLookups.contains { !$0.isPinned })
        } label: {
            Label("Filter", systemImage: isFiltering
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
    }

    private func recentRow(_ record: LookupRecord) -> some View {
        NavigationLink {
            ResultsView(vehicle: record.vehicle, category: record.category)
        } label: {
            HStack(spacing: 14) {
                IconTile(systemImage: record.category.systemImage, tint: record.category.tint, size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("\(record.vehicle.displayName) • \(record.category.title)")
                            .font(.dyslexic(.headline))
                        if record.isPinned {
                            Image(systemName: "pin.fill")
                                .font(.caption)
                                .foregroundStyle(AppColors.mainBlue)
                                .accessibilityLabel("Saved")
                        }
                    }
                    if let label = record.label {
                        label.text
                            .font(.dyslexic(.caption).weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(AppColors.mainBlue.opacity(0.12), in: Capsule())
                            .foregroundStyle(AppColors.mainBlue)
                    }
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
                editingRecord = record
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(AppColors.mainBlue)
        }
        .swipeActions(edge: .leading) {
            Button {
                model.togglePinned(record)
            } label: {
                Label(record.isPinned ? "Unpin" : "Save Search",
                      systemImage: record.isPinned ? "pin.slash" : "pin")
            }
            .tint(.orange)
        }
        .contextMenu {
            Button {
                model.togglePinned(record)
            } label: {
                Label(record.isPinned ? "Unpin" : "Save Search",
                      systemImage: record.isPinned ? "pin.slash" : "pin")
            }
            Menu {
                Button("Work") { model.setLabel(.work, for: record) }
                Button("Project") { model.setLabel(.project, for: record) }
                Button("Personal") { model.setLabel(.personal, for: record) }
                Button("Custom…") {
                    customLabelText = record.label?.customName ?? ""
                    customLabelRecord = record
                }
                if record.label != nil {
                    Divider()
                    Button("No Label", role: .destructive) {
                        model.setLabel(nil, for: record)
                    }
                }
            } label: {
                Label("Label", systemImage: "tag")
            }
            Button {
                editingRecord = record
            } label: {
                Label("Edit Search", systemImage: "pencil")
            }
            Button {
                model.saveToGarage(record.vehicle)
            } label: {
                Label("Save to Garage", systemImage: "bookmark")
            }
            Button(role: .destructive) {
                model.removeRecent(record)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
