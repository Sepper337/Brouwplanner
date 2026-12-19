import SwiftUI

@MainActor
struct CatalogView: View {
    @ObservedObject var model: AppModel
    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredGroups) { group in
                    Section("\(group.title) (\(group.entries.count))") {
                        ForEach(group.entries) { entry in
                            NavigationLink {
                                CatalogDetailView(entry: entry)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.title)
                                        .font(.subheadline)
                                    if !entry.subtitle.isEmpty {
                                        Text(entry.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Catalogus")
            .searchable(text: $searchText, prompt: "Zoek bier of ingrediënt")
            .overlay {
                if filteredGroups.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }

    private var filteredGroups: [CatalogGroup] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.catalog.groups.compactMap { group in
            guard !query.isEmpty else {
                return group
            }
            let entries = group.entries.filter { entry in
                entry.title.localizedCaseInsensitiveContains(query) ||
                entry.subtitle.localizedCaseInsensitiveContains(query) ||
                entry.details.contains { $0.value.localizedCaseInsensitiveContains(query) }
            }
            return entries.isEmpty ? nil : CatalogGroup(title: group.title, entries: entries)
        }
    }
}

@MainActor
struct CatalogDetailView: View {
    let entry: CatalogEntry

    var body: some View {
        List {
            Section(entry.title) {
                ForEach(entry.details) { detail in
                    LabeledContent(detail.label) {
                        Text(detail.value)
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .navigationTitle(entry.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
