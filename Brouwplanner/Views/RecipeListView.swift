import SwiftUI

@MainActor
struct RecipeListView: View {
    @ObservedObject var model: AppModel
    @State private var recipesPendingDeletion: [Recipe] = []
    @State private var recipePendingDeletion: Recipe?

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            Group {
                if model.sortedRecipes.isEmpty {
                    ScrollView {
                        BrewEmptyState(
                            systemImage: "books.vertical.fill",
                            title: "Jouw eerste brouwsel begint hier",
                            message: "Maak een recept en volg vier overzichtelijke fasen. Alles wordt lokaal op deze iPhone bewaard.",
                            actionTitle: "Maak een nieuw brouwsel",
                            action: { model.createRecipe() }
                        )
                        .padding()
                    }
                    .brewScrollBackground()
                } else {
                    List {
                        Section {
                            BrewHeroCard {
                                VStack(alignment: .leading, spacing: 14) {
                                    HStack {
                                        Text("Jouw brouwcollectie")
                                            .font(.title2.weight(.bold))
                                            .foregroundStyle(BrewTheme.onHero)
                                        Spacer()
                                        BrewIconBadge("books.vertical.fill", color: .white)
                                    }
                                    Text("\(model.sortedRecipes.count) recepten • \(model.customIngredients.count) eigen ingrediënten")
                                        .font(.subheadline)
                                        .foregroundStyle(BrewTheme.heroSecondary)
                                    BrewInfoBadge("Alleen op deze iPhone", color: BrewTheme.heroSecondary)
                                    Button {
                                        model.createRecipe()
                                    } label: {
                                        Label("Nieuw brouwsel", systemImage: "plus")
                                    }
                                    .buttonStyle(BrewButtonStyle(kind: .primary))
                                }
                            }
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        }

                        Section {
                            ForEach(model.sortedRecipes) { recipe in
                                BrewRecipeCard(recipe: recipe)
                                    .onTapGesture {
                                        model.selectRecipe(recipe.id)
                                    }
                                    .contentShape(Rectangle())
                                    .accessibilityRole(.button)
                                    .accessibilityLabel("Open \(recipe.name)")
                                .listRowBackground(Color.clear)
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                .contextMenu {
                                    Button {
                                        model.duplicateRecipe(recipe.id)
                                    } label: {
                                        Label("Dupliceer", systemImage: "plus.square.on.square")
                                    }
                                    Button(role: .destructive) {
                                        recipePendingDeletion = recipe
                                    } label: {
                                        Label("Verwijder", systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        recipePendingDeletion = recipe
                                    } label: {
                                        Label("Verwijder", systemImage: "trash")
                                    }
                                    Button {
                                        model.duplicateRecipe(recipe.id)
                                    } label: {
                                        Label("Dupliceer", systemImage: "plus.square.on.square")
                                    }
                                    .tint(BrewTheme.blue)
                                }
                                .confirmationDialog(
                                    "Dit brouwsel definitief verwijderen?",
                                    isPresented: Binding(
                                        get: { recipePendingDeletion?.id == recipe.id },
                                        set: { if !$0 { recipePendingDeletion = nil } }
                                    ),
                                    titleVisibility: .visible
                                ) {
                                    Button("Verwijder", role: .destructive) {
                                        model.deleteRecipe(recipe.id)
                                        recipePendingDeletion = nil
                                    }
                                    Button("Annuleer", role: .cancel) {
                                        recipePendingDeletion = nil
                                    }
                                } message: {
                                    Text("\(recipe.name) kan niet worden hersteld.")
                                }
                            }
                            .onDelete { offsets in
                                let recipes = model.sortedRecipes
                                let selected = offsets.map { recipes[$0] }
                                if selected.count == 1, let recipe = selected.first {
                                    recipePendingDeletion = recipe
                                } else {
                                    recipesPendingDeletion = selected
                                }
                            }
                        } header: {
                            BrewSectionHeader("Recent bewerkt", subtitle: "Tik om een recept te openen", systemImage: "clock.fill")
                        } footer: {
                            Text("Gebruik Wijzig, het contextmenu of veeg naar links om recepten te beheren.")
                                .font(.caption)
                                .foregroundStyle(BrewTheme.secondaryText)
                        }

                        Section {
                            LazyVGrid(columns: columns, spacing: 12) {
                                BrewMetricCard(
                                    title: "Recepten",
                                    value: "\(model.sortedRecipes.count)",
                                    systemImage: "books.vertical.fill",
                                    color: BrewTheme.accent
                                )
                                BrewMetricCard(
                                    title: "Eigen ingrediënten",
                                    value: "\(model.customIngredients.count)",
                                    systemImage: "leaf.fill",
                                    color: BrewTheme.green
                                )
                            }
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        } header: {
                            BrewSectionHeader("Snel overzicht", systemImage: "chart.bar.fill", color: BrewTheme.blue)
                        }
                    }
                    .listStyle(.plain)
                    .listRowSeparator(.hidden)
                    .brewScrollBackground()
                    .scrollDismissesKeyboard(.interactively)
                    .keyboardDoneToolbar()
                }
            }
            .navigationTitle("Brouwplanner")
            .toolbar {
                if !model.sortedRecipes.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        EditButton()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.createRecipe()
                    } label: {
                        Label("Nieuw brouwsel", systemImage: "plus")
                    }
                }
            }
            .confirmationDialog(
                recipesPendingDeletion.count == 1 ? "Dit brouwsel definitief verwijderen?" : "\(recipesPendingDeletion.count) brouwsels definitief verwijderen?",
                isPresented: Binding(
                    get: { !recipesPendingDeletion.isEmpty },
                    set: { if !$0 { recipesPendingDeletion = [] } }
                ),
                titleVisibility: .visible
            ) {
                Button("Verwijder", role: .destructive) {
                    for recipe in recipesPendingDeletion {
                        model.deleteRecipe(recipe.id)
                    }
                    recipesPendingDeletion = []
                }
                Button("Annuleer", role: .cancel) {
                    recipesPendingDeletion = []
                }
            } message: {
                if recipesPendingDeletion.count == 1, let recipe = recipesPendingDeletion.first {
                    Text("\(recipe.name) kan niet worden hersteld.")
                } else {
                    Text("De geselecteerde brouwsels kunnen niet worden hersteld.")
                }
            }
        }
    }
}

@MainActor
private struct BrewRecipeCard: View {
    let recipe: Recipe

    var body: some View {
        BrewCard {
            HStack(spacing: 14) {
                BrewIconBadge("mug.fill", color: BrewTheme.gold, size: 50)
                VStack(alignment: .leading, spacing: 6) {
                    Text(recipe.name)
                        .font(.headline)
                        .foregroundStyle(BrewTheme.text)
                        .lineLimit(2)
                    Text(style)
                        .font(.subheadline)
                        .foregroundStyle(BrewTheme.accent)
                        .lineLimit(1)
                    HStack(spacing: 12) {
                        Label(volume, systemImage: "drop.fill")
                        Label(date, systemImage: "calendar")
                    }
                    .font(.caption)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(BrewTheme.secondaryText)
            }
        }
    }

    private var style: String {
        let value = recipe.cells[CellKey.planner("A2")]?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? "Eigen recept" : value
    }

    private var volume: String {
        let value = recipe.cells[CellKey.planner("B3")]?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? "Volume niet ingesteld" : "\(value) L"
    }

    private var date: String {
        recipe.updatedAt.formatted(date: .abbreviated, time: .omitted)
    }
}
