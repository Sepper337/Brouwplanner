import SwiftUI

@MainActor
struct RecipeListView: View {
    @ObservedObject var model: AppModel
    @State private var recipesPendingDeletion: [Recipe] = []
    @State private var recipePendingDeletion: Recipe?

    private var bulkDeleteTitle: String {
        recipesPendingDeletion.count == 1 ? "Dit brouwsel definitief verwijderen?" : "\(recipesPendingDeletion.count) brouwsels definitief verwijderen?"
    }

    private var bulkDeleteMessage: String {
        guard recipesPendingDeletion.count == 1, let recipe = recipesPendingDeletion.first else {
            return "De geselecteerde brouwsels kunnen niet worden hersteld."
        }
        return "\(recipe.name) kan niet worden hersteld."
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.sortedRecipes.isEmpty {
                    ScrollView {
                        BrewEmptyState(
                            systemImage: "books.vertical.fill",
                            title: "Jouw eerste brouwsel begint hier",
                            message: "Maak een recept en volg vier overzichtelijke fasen. Alles wordt lokaal op dit apparaat bewaard.",
                            actionTitle: "Maak een nieuw brouwsel",
                            action: { model.createRecipe() }
                        )
                        .padding()
                    }
                    .brewScrollBackground()
                    .brewContentFrame(maxWidth: BrewLayout.readingContentWidth)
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
                                    BrewInfoBadge("Alleen op dit apparaat", color: BrewTheme.heroSecondary)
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

                        if !recipesPendingDeletion.isEmpty {
                            Section {
                                RecipeDeleteConfirmationView(
                                    title: bulkDeleteTitle,
                                    message: bulkDeleteMessage,
                                    onCancel: { recipesPendingDeletion = [] },
                                    onConfirm: {
                                        for recipe in recipesPendingDeletion {
                                            model.deleteRecipe(recipe.id)
                                        }
                                        recipesPendingDeletion = []
                                    }
                                )
                                .listRowBackground(Color.clear)
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            }
                        }

                        Section {
                            ForEach(model.sortedRecipes) { recipe in
                                RecipeRowView(
                                    recipe: recipe,
                                    model: model,
                                    recipePendingDeletion: $recipePendingDeletion
                                )
                            }
                            .onDelete { offsets in
                                let recipes = model.sortedRecipes
                                let selected = offsets.map { recipes[$0] }
                                model.clearMessages()
                                model.validationMessage = nil
                                if selected.count == 1, let recipe = selected.first {
                                    recipePendingDeletion = recipe
                                } else {
                                    recipesPendingDeletion = selected
                                }
                            }
                        } header: {
                            BrewSectionHeader("Recent bewerkt", subtitle: "Tik om een recept te openen", systemImage: "clock.fill")
                        }

                        Section {
                            BrewAdaptiveGrid(
                                minimumColumnWidth: 220,
                                maximumColumnCount: 2,
                                compactColumnCount: 2,
                                spacing: 12
                            ) {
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
                    .brewContentFrame()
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
        }
    }
}

@MainActor
private struct RecipeRowView: View {
    let recipe: Recipe
    @ObservedObject var model: AppModel
    @Binding var recipePendingDeletion: Recipe?

    var body: some View {
        VStack(spacing: 8) {
            BrewRecipeCard(recipe: recipe)
                .onTapGesture {
                    model.selectRecipe(recipe.id)
                }
                .contentShape(Rectangle())
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Open \(recipe.name)")
                .contextMenu {
                    duplicateButton
                    deleteButton
                }

            if showsDeleteConfirmation {
                RecipeDeleteConfirmationView(
                    title: "Dit brouwsel definitief verwijderen?",
                    message: "\(recipe.name) kan niet worden hersteld.",
                    onCancel: { recipePendingDeletion = nil },
                    onConfirm: {
                        model.deleteRecipe(recipe.id)
                        recipePendingDeletion = nil
                    }
                )
            }
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            deleteButton
            duplicateButton.tint(BrewTheme.blue)
        }
    }

    private var duplicateButton: some View {
        Button {
            model.duplicateRecipe(recipe.id)
        } label: {
            Label("Dupliceer", systemImage: "plus.square.on.square")
        }
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            model.clearMessages()
            model.validationMessage = nil
            recipePendingDeletion = recipe
        } label: {
            Label("Verwijder", systemImage: "trash")
        }
    }

    private var showsDeleteConfirmation: Bool {
        recipePendingDeletion?.id == recipe.id
    }
}

@MainActor
private struct RecipeDeleteConfirmationView: View {
    let title: String
    let message: String
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundStyle(BrewTheme.text)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(BrewTheme.secondaryText)
            BrewAccessibilityStack(spacing: 12) {
                Button("Annuleer", action: onCancel)
                    .buttonStyle(BrewButtonStyle(kind: .secondary))
                Button("Verwijder", role: .destructive, action: onConfirm)
                    .buttonStyle(BrewButtonStyle(kind: .destructive))
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BrewTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(BrewTheme.border, lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
    }
}

@MainActor
private struct BrewRecipeCard: View {
    let recipe: Recipe

    var body: some View {
        BrewCard {
            HStack(spacing: 14) {
                BrewIconBadge("trappist.glass", color: BrewTheme.gold, size: 50)
                VStack(alignment: .leading, spacing: 6) {
                    Text(recipe.name)
                        .font(.headline)
                        .foregroundStyle(BrewTheme.text)
                        .lineLimit(2)
                    Text(style)
                        .font(.subheadline)
                        .foregroundStyle(BrewTheme.accent)
                        .lineLimit(1)
                    BrewAccessibilityStack(spacing: 12) {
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
