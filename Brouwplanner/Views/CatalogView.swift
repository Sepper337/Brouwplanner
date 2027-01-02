import SwiftUI

@MainActor
struct CatalogView: View {
    @ObservedObject var model: AppModel
    @State private var searchText = ""
    @State private var selectedGroup = "all"
    @State private var showingCustomEditor = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        NavigationStack {
            List {
                Section {
                    BrewHeroCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Jouw ingredientenbibliotheek")
                                        .font(.title2.weight(.bold))
                                        .foregroundStyle(BrewTheme.onHero)
                                    Text("\(catalogCount) items • \(model.customIngredients.count) eigen")
                                        .font(.subheadline)
                                        .foregroundStyle(BrewTheme.heroSecondary)
                                }
                                Spacer()
                                BrewIconBadge("leaf.fill", color: .white, size: 52)
                            }
                            Button {
                                showingCustomEditor = true
                            } label: {
                                Label("Eigen ingrediënt toevoegen", systemImage: "plus")
                            }
                            .buttonStyle(BrewButtonStyle(kind: .primary))
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section {
                    BrewPhasePicker(items: categoryItems, selection: $selectedGroup)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                } header: {
                    BrewSectionHeader("Categorieën", systemImage: "square.grid.2x2.fill", color: BrewTheme.blue)
                }

                ForEach(filteredGroups) { group in
                    Section {
                        if horizontalSizeClass == .regular {
                            BrewAdaptiveGrid(
                                minimumColumnWidth: 280,
                                maximumColumnCount: 3,
                                compactColumnCount: 1,
                                spacing: 12
                            ) {
                                ForEach(group.entries) { entry in
                                    catalogLink(for: entry, group: group)
                                }
                            }
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        } else {
                            ForEach(group.entries) { entry in
                                catalogLink(for: entry, group: group)
                                    .listRowBackground(Color.clear)
                                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            }
                        }
                    } header: {
                        BrewSectionHeader(
                            group.title,
                            subtitle: "\(group.entries.count) items",
                            systemImage: BrewTheme.icon(for: group.title),
                            color: BrewTheme.accent(for: group.title)
                        )
                    }
                }

                if model.customIngredients.isEmpty, searchText.isEmpty, activeGroup == nil {
                    Section {
                        BrewCard {
                            VStack(alignment: .leading, spacing: 12) {
                                BrewSectionHeader(
                                    "Maak de catalogus persoonlijk",
                                    subtitle: "Bewaar eigen eigenschappen lokaal op dit apparaat",
                                    systemImage: "person.fill",
                                    color: BrewTheme.purple
                                )
                                Button {
                                    showingCustomEditor = true
                                } label: {
                                    Label("Voeg je eerste ingrediënt toe", systemImage: "plus.circle.fill")
                                }
                                .buttonStyle(BrewButtonStyle(kind: .secondary))
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }
                }
            }
            .listStyle(.plain)
            .listRowSeparator(.hidden)
            .brewScrollBackground()
            .brewContentFrame()
            .navigationTitle("Catalogus")
            .searchable(text: $searchText, prompt: "Zoek naam of eigenschap")
            .scrollDismissesKeyboard(.interactively)
            .keyboardDoneToolbar()
            .toolbar {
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
                    ScrollView {
                        BrewEmptyState(
                            systemImage: searchText.isEmpty ? "leaf" : "magnifyingglass",
                            title: searchText.isEmpty ? "Geen ingrediënten" : "Geen resultaten",
                            message: searchText.isEmpty ? "Kies een andere categorie of voeg een eigen ingrediënt toe." : "Probeer een andere naam of eigenschap.",
                            actionTitle: searchText.isEmpty ? "Voeg ingrediënt toe" : "Wis zoekopdracht",
                            action: {
                                if searchText.isEmpty {
                                    showingCustomEditor = true
                                } else {
                                    searchText = ""
                                }
                            }
                        )
                        .padding()
                    }
                    .brewScrollBackground()
                }
            }
            .sheet(isPresented: $showingCustomEditor) {
                CustomIngredientEditorView(ingredient: nil, model: model)
            }
        }
    }

    @ViewBuilder
    private func catalogLink(for entry: CatalogEntry, group: CatalogGroup) -> some View {
        NavigationLink {
            CatalogDetailView(entry: entry, model: model, groupTitle: group.title)
        } label: {
            BrewCatalogRow(
                entry: entry,
                groupTitle: group.title,
                isCustom: model.customIngredients.contains { $0.catalogID == entry.id }
            )
        }
    }

    private var activeGroup: String? {
        guard selectedGroup != "all", model.catalog.groups.contains(where: { $0.title == selectedGroup }) else {
            return nil
        }
        return selectedGroup
    }

    private var categoryItems: [BrewPhaseItem] {
        [BrewPhaseItem(id: "all", title: "Alles", systemImage: "square.grid.2x2.fill")] + model.catalog.groups.map {
            BrewPhaseItem(id: $0.title, title: $0.title, systemImage: BrewTheme.icon(for: $0.title))
        }
    }

    private var catalogCount: Int {
        model.catalog.groups.flatMap(\.entries).count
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
private struct BrewCatalogRow: View {
    let entry: CatalogEntry
    let groupTitle: String
    let isCustom: Bool

    var body: some View {
        BrewCard {
            HStack(spacing: 12) {
                BrewIconBadge(
                    BrewTheme.icon(for: groupTitle),
                    color: BrewTheme.accent(for: groupTitle),
                    size: 44
                )
                VStack(alignment: .leading, spacing: 5) {
                    Text(entry.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BrewTheme.text)
                        .lineLimit(2)
                    if !entry.subtitle.isEmpty {
                        Text(entry.subtitle)
                            .font(.caption)
                            .foregroundStyle(BrewTheme.secondaryText)
                            .lineLimit(2)
                    }
                    if isCustom {
                        Text("EIGEN INGREDIËNT")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(BrewTheme.accent)
                    }
                }
                Spacer()
            }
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
    private let groupTitle: String

    init(entry: CatalogEntry, model: AppModel, groupTitle: String = "Catalogus") {
        self.model = model
        fallbackEntry = entry
        entryID = entry.id
        self.groupTitle = groupTitle
    }

    var body: some View {
        List {
            Section {
                BrewHeroCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 14) {
                            BrewIconBadge(
                                BrewTheme.icon(for: groupTitle),
                                color: .white,
                                size: 52
                            )
                            VStack(alignment: .leading, spacing: 6) {
                                Text(entry.title)
                                    .font(.title2.weight(.bold))
                                    .foregroundStyle(BrewTheme.onHero)
                                    .lineLimit(2)
                                if !entry.subtitle.isEmpty {
                                    Text(entry.subtitle)
                                        .font(.subheadline)
                                        .foregroundStyle(BrewTheme.heroSecondary)
                                        .lineLimit(3)
                                }
                            }
                        }
                        BrewInfoBadge(
                            customIngredient == nil ? "Standaardcatalogus" : "Eigen ingrediënt",
                            systemImage: customIngredient == nil ? "books.vertical.fill" : "person.fill",
                            color: BrewTheme.heroSecondary
                        )
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }

            Section {
                if entry.details.isEmpty {
                    Text("Geen eigenschappen ingevuld.")
                        .foregroundStyle(BrewTheme.secondaryText)
                } else {
                    ForEach(entry.details) { detail in
                        LabeledContent(detail.label) {
                            Text(detail.value)
                                .foregroundStyle(BrewTheme.text)
                                .multilineTextAlignment(.trailing)
                                .textSelection(.enabled)
                        }
                    }
                }
            } header: {
                BrewSectionHeader("Eigenschappen", systemImage: "list.bullet.rectangle.fill", color: BrewTheme.blue)
            }

            if customIngredient != nil {
                Section {
                    Text("Kies dit ingrediënt in het tabblad Recept bij de bijbehorende categorie. De eigenschappen worden dan naar dat recept gekopieerd.")
                        .font(.subheadline)
                        .foregroundStyle(BrewTheme.secondaryText)
                } header: {
                    BrewSectionHeader("Gebruik in recepten", systemImage: "arrow.right.circle.fill", color: BrewTheme.green)
                }

                Section {
                    Button("Wijzig ingrediënt") {
                        showingEditor = true
                    }
                    .buttonStyle(BrewButtonStyle(kind: .secondary))
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    Button("Verwijder ingrediënt", role: .destructive) {
                        showingDeleteConfirmation = true
                    }
                    .buttonStyle(BrewButtonStyle(kind: .destructive))
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                } header: {
                    BrewSectionHeader("Beheer", systemImage: "gearshape.fill", color: BrewTheme.purple)
                }
            }
        }
        .listStyle(.plain)
        .listRowSeparator(.hidden)
        .brewScrollBackground()
        .brewContentFrame(maxWidth: BrewLayout.formContentWidth)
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
