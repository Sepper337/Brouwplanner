import SwiftUI

@MainActor
struct CatalogView: View {
    @ObservedObject var model: AppModel
    @State private var searchText = ""
    @State private var selectedGroup: String?
    @State private var showingCustomEditor = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredGroups) { group in
                    Section("\(group.title) (\(group.entries.count))") {
                        ForEach(group.entries) { entry in
                            NavigationLink {
                                CatalogDetailView(entry: entry, model: model)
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
                                    if model.customIngredients.contains(where: { $0.catalogID == entry.id }) {
                                        Text("Eigen ingrediënt")
                                            .font(.caption2)
                                            .foregroundStyle(.tint)
                                    }
                                }
                            }
                        }
                    }
                }
                if model.customIngredients.isEmpty, searchText.isEmpty, activeGroup == nil {
                    Section("Eigen ingrediënten") {
                        Button {
                            showingCustomEditor = true
                        } label: {
                            Label("Voeg je eerste ingrediënt toe", systemImage: "plus.circle")
                        }
                        Text("Bewaar eigen mouten, suikers, hop, gisten, additieven of bieren met hun eigenschappen op deze iPhone.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Catalogus")
            .searchable(text: $searchText, prompt: "Zoek naam of eigenschap")
            .scrollDismissesKeyboard(.interactively)
            .keyboardDoneToolbar()
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu(activeGroup ?? "Categorie") {
                        Button("Alle categorieën") {
                            selectedGroup = nil
                        }
                        ForEach(model.catalog.groups) { group in
                            Button("\(group.title) (\(group.entries.count))") {
                                selectedGroup = group.title
                            }
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCustomEditor = true
                    } label: {
                        Label("Eigen ingrediënt toevoegen", systemImage: "plus")
                    }
                }
            }
            .overlay {
                if filteredGroups.isEmpty {
                    if searchText.isEmpty {
                        ContentUnavailableView(
                            "Geen ingrediënten",
                            systemImage: "leaf",
                            description: Text("Kies een andere categorie of voeg een eigen ingrediënt toe.")
                        )
                    } else {
                        ContentUnavailableView.search(text: searchText)
                    }
                }
            }
            .sheet(isPresented: $showingCustomEditor) {
                CustomIngredientEditorView(ingredient: nil, model: model)
            }
        }
    }

    private var activeGroup: String? {
        guard let selectedGroup, model.catalog.groups.contains(where: { $0.title == selectedGroup }) else {
            return nil
        }
        return selectedGroup
    }

    private var filteredGroups: [CatalogGroup] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.catalog.groups.compactMap { group in
            guard activeGroup == nil || group.title == activeGroup else {
                return nil
            }
            let entries = group.entries.filter { entry in
                guard !query.isEmpty else {
                    return true
                }
                return entry.title.localizedCaseInsensitiveContains(query) ||
                entry.subtitle.localizedCaseInsensitiveContains(query) ||
                entry.details.contains {
                    $0.label.localizedCaseInsensitiveContains(query) ||
                    $0.value.localizedCaseInsensitiveContains(query)
                }
            }
            return entries.isEmpty && !query.isEmpty ? nil : CatalogGroup(title: group.title, entries: entries)
        }
    }
}

@MainActor
struct CatalogDetailView: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingEditor = false
    @State private var showingDeleteConfirmation = false

    private let fallbackEntry: CatalogEntry
    private let entryID: String

    init(entry: CatalogEntry, model: AppModel) {
        self.model = model
        fallbackEntry = entry
        entryID = entry.id
    }

    var body: some View {
        List {
            Section(entry.title) {
                if entry.details.isEmpty {
                    Text("Geen eigenschappen ingevuld.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(entry.details) { detail in
                        LabeledContent(detail.label) {
                            Text(detail.value)
                                .multilineTextAlignment(.trailing)
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            if customIngredient != nil {
                Section("Gebruik in recepten") {
                    Text("Kies dit ingrediënt in het tabblad Recept bij de bijbehorende categorie. De eigenschappen worden dan naar dat recept gekopieerd.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Beheer") {
                    Button("Wijzig ingrediënt") {
                        showingEditor = true
                    }
                    Button("Verwijder ingrediënt", role: .destructive) {
                        showingDeleteConfirmation = true
                    }
                }
            }
        }
        .navigationTitle(entry.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Label("Catalogus", systemImage: "chevron.left")
                }
            }
        }
        .sheet(isPresented: $showingEditor) {
            CustomIngredientEditorView(ingredient: customIngredient, model: model)
        }
        .confirmationDialog(
            "Eigen ingrediënt verwijderen?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Verwijder", role: .destructive) {
                if let customIngredient, model.deleteCustomIngredient(customIngredient.id) {
                    dismiss()
                }
            }
            Button("Annuleer", role: .cancel) {}
        } message: {
            Text("Bestaande recepten behouden de eigenschappen die al naar het recept zijn gekopieerd.")
        }
    }

    private var customIngredient: CustomIngredient? {
        model.customIngredients.first { $0.catalogID == entryID }
    }

    private var entry: CatalogEntry {
        customIngredient?.catalogEntry ?? fallbackEntry
    }
}
