import SwiftUI

@MainActor
struct RecipeListView: View {
    @ObservedObject var model: AppModel
    @State private var recipesPendingDeletion: [Recipe] = []

    var body: some View {
        NavigationStack {
            Group {
                if model.sortedRecipes.isEmpty {
                    ContentUnavailableView(
                        "Nog geen brouwsels",
                        systemImage: "books.vertical",
                        description: Text("Maak een recept om de Excel-planner te vervangen. Alles wordt lokaal op deze iPhone bewaard.")
                    )
                } else {
                    List {
                        Section {
                            ForEach(model.sortedRecipes) { recipe in
                                Button {
                                    model.selectRecipe(recipe.id)
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(recipe.name)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Text(recipe.updatedAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .contextMenu {
                                    Button {
                                        model.duplicateRecipe(recipe.id)
                                    } label: {
                                        Label("Dupliceer", systemImage: "plus.square.on.square")
                                    }
                                    Button(role: .destructive) {
                                        recipesPendingDeletion = [recipe]
                                    } label: {
                                        Label("Verwijder", systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        recipesPendingDeletion = [recipe]
                                    } label: {
                                        Label("Verwijder", systemImage: "trash")
                                    }
                                    Button {
                                        model.duplicateRecipe(recipe.id)
                                    } label: {
                                        Label("Dupliceer", systemImage: "plus.square.on.square")
                                    }
                                    .tint(.orange)
                                }
                            }
                            .onDelete { offsets in
                                let recipes = model.sortedRecipes
                                recipesPendingDeletion = offsets.map { recipes[$0] }
                            }
                        } footer: {
                            Text("Tik op Wijzig om te verwijderen, houd een recept ingedrukt voor meer acties of veeg naar links.")
                        }
                    }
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
