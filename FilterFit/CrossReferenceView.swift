import SwiftUI

/// Enter any filter part number to see known interchangeable numbers across
/// brands, plus links to each brand's official finder to confirm fitment.
struct CrossReferenceView: View {
    @Environment(\.openURL) private var openURL

    @State private var query: String = ""
    @State private var results: [PartCrossReference] = []
    @State private var hasSearched = false

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        Form {
            Section("Part Number") {
                TextField("e.g. 90915-YZZF2, PH7317, 51348", text: $query)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.system(.body, design: .monospaced))
                    .onSubmit(search)

                Button {
                    search()
                } label: {
                    Label("Find Cross-References", systemImage: "arrow.left.arrow.right")
                }
                .disabled(trimmedQuery.count < 3)
            }

            if hasSearched {
                if results.isEmpty {
                    Section {
                        Text("No interchange match in our catalog for \"\(trimmedQuery)\". Use the official finders below to confirm an equivalent.")
                            .font(.dyslexic(.subheadline))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ForEach(results) { group in
                        Section(group.application) {
                            ForEach(group.parts) { part in
                                HStack {
                                    Text(part.brand)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text(part.partNumber)
                                        .font(.body.monospaced())
                                        .textSelection(.enabled)
                                }
                            }
                        }
                    }
                }

                Section("Verify & Buy") {
                    Text("Cross-references are a starting point — always confirm fitment with the official finder before buying.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)

                    Button {
                        openURL(ExternalLinks.oilFilterCrossReferenceSearch(model: trimmedQuery))
                    } label: {
                        Label("Full cross-reference database", systemImage: "square.stack.3d.up")
                    }

                    finderButton("WIX Filter Finder", ExternalLinks.wixFinder)
                    finderButton("FRAM Parts Search", ExternalLinks.framFinder)
                    finderButton("Purolator Part Finder", ExternalLinks.purolatorFinder)
                    finderButton("K&N Filter Finder", ExternalLinks.knFilterFinder)
                    finderButton("AMSOIL Master Cross-Reference", ExternalLinks.amsoilFilterCrossRef)
                    finderButton("NAPA Filter Lookup", ExternalLinks.napaFilterFinder)
                    finderButton("Baldwin Filter Finder", ExternalLinks.baldwinFilterFinder)
                    finderButton("Luber-finer Catalog", ExternalLinks.luberFinerFilters)
                    finderButton("Champion Labs Part Search", ExternalLinks.champLabsSearch)

                    Button {
                        openURL(ExternalLinks.sourceSearch(domain: "rockauto.com", query: trimmedQuery))
                    } label: {
                        Label("Search RockAuto for \"\(trimmedQuery)\"", systemImage: "magnifyingglass")
                    }
                    Button {
                        openURL(ExternalLinks.sourceSearch(domain: "amazon.com", query: "\(trimmedQuery) oil filter"))
                    } label: {
                        Label("Search Amazon for \"\(trimmedQuery)\"", systemImage: "magnifyingglass")
                    }
                }
            }
        }
        .navigationTitle("Cross-Reference")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func search() {
        results = CrossReferenceCatalog.lookup(trimmedQuery)
        hasSearched = !trimmedQuery.isEmpty
    }

    private func finderButton(_ title: String, _ url: URL) -> some View {
        Button {
            openURL(url)
        } label: {
            Label(title, systemImage: "arrow.up.right.square")
        }
    }
}

#Preview {
    NavigationStack { CrossReferenceView() }
}
