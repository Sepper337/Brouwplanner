import SwiftUI

@MainActor
struct RecipeListView: View {
    @ObservedObject var model: AppModel
    @State private var recipePendingDeletion: Recipe?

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
                                .tint(.orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Brouwplanner")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.createRecipe()
                    } label: {
                        Label("Nieuw brouwsel", systemImage: "plus")
                    }
                }
            }
            .confirmationDialog(
                "Dit brouwsel definitief verwijderen?",
                isPresented: Binding(
                    get: { recipePendingDeletion != nil },
                    set: { if !$0 { recipePendingDeletion = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Verwijder", role: .destructive) {
                    if let recipePendingDeletion {
                        model.deleteRecipe(recipePendingDeletion.id)
                    }
                    recipePendingDeletion = nil
                }
                Button("Annuleer", role: .cancel) {
                    recipePendingDeletion = nil
                }
            }
        }
    }
}
