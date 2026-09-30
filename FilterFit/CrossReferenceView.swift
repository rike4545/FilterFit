import SwiftUI

/// Enter any filter part number to see known interchangeable numbers across
/// brands, plus links to each brand's official finder to confirm fitment.
struct CrossReferenceView: View {
    @Environment(\.openURL) private var openURL

    @State private var query: String = ""
    @State private var results: [PartCrossReference] = []
    @State private var framMatches: [FramCoreEquivalent] = []
    @State private var airMatches: [ACCAirFilterEntry] = []
    @State private var hasSearched = false

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        Form {
            Section("Part Number") {
                TextField("e.g. 90915-YZZF2, PH4967, 51394", text: $query)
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
                if results.isEmpty && framMatches.isEmpty && airMatches.isEmpty {
                    Section {
                        Text("No interchange match in our catalog for \"\(trimmedQuery)\". Use the official finders below to confirm an equivalent.")
                            .font(.dyslexic(.subheadline))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ForEach(results) { group in
                        Section(group.application) {
                            ForEach(group.parts) { part in
                                partRow(part.brand, part.partNumber)
                            }
                        }
                    }
                }

                // Listed after the verified interchange groups: this chart is a
                // store notice, not a manufacturer catalog, so it ranks lower.
                ForEach(framMatches) { row in
                    Section("FRAM CORE Substitution") {
                        partRow("FRAM CORE", row.framCore)
                        partRow("Purolator ServiceTech", row.purolatorServiceTech)
                        partRow("Service Champ (Walmart)", row.serviceChamp)

                        if let note = row.note {
                            Text(note)
                                .font(.dyslexic(.caption))
                                .foregroundStyle(.secondary)
                        }

                        Button {
                            openURL(ExternalLinks.amazonSearch("Purolator \(row.purolatorServiceTech) oil filter"))
                        } label: {
                            Label("Search Amazon for \(row.purolatorServiceTech)", systemImage: "magnifyingglass")
                        }
                    }
                }

                if !framMatches.isEmpty {
                    Section {
                        Text("Source: a Walmart in-store notice listing out-of-stock FRAM CORE filters and their suggested replacements — not a manufacturer catalog. Confirm fitment before buying.")
                            .font(.dyslexic(.caption))
                            .foregroundStyle(.secondary)
                    }
                }

                // Engine air filters. The application text is the catalogue's
                // own wording and is shown rather than parsed, so the reader
                // checks the year and engine themselves — see
                // ACCAirFilterCrossReference on why it is not matched to a
                // vehicle automatically.
                ForEach(airMatches) { row in
                    Section("Engine Air Filter") {
                        Text(row.application)
                            .font(.dyslexic(.subheadline))

                        if !row.framPartNumber.isEmpty {
                            partRow("FRAM", row.framPartNumber)
                        }
                        ForEach(row.crossReferences.sorted(by: { $0.key < $1.key }), id: \.key) { brand, number in
                            partRow(ACCAirFilterCrossReference.displayName(forKey: brand), number)
                        }
                    }
                }

                if !airMatches.isEmpty {
                    Section {
                        Text("Engine air filter interchange from a shop cross-reference chart. The application line is the chart's own wording — check the year range and engine against your vehicle before buying.")
                            .font(.dyslexic(.caption))
                            .foregroundStyle(.secondary)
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
                        openURL(ExternalLinks.amazonSearch("\(trimmedQuery) oil filter"))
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
        framMatches = FramCoreCrossReference.matches(trimmedQuery)
        airMatches = ACCAirFilterCrossReference.matches(trimmedQuery)
        hasSearched = !trimmedQuery.isEmpty
    }

    private func partRow(_ label: String, _ number: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(number)
                .font(.body.monospaced())
                .textSelection(.enabled)
        }
    }

    /// Takes a `LocalizedStringKey`, not a `String` — the `String` overload of
    /// `Label` is verbatim, so these titles were never going through the strings
    /// table no matter what was in it.
    private func finderButton(_ title: LocalizedStringKey, _ url: URL) -> some View {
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
