import SwiftUI

@MainActor
struct RecipeEditorView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if model.hasSelectedRecipe {
                    Form {
                        GeneralSection(model: model)
                        PredictionSection(model: model)
                        FermentablesSection(model: model)
                        MashSection(model: model)
                        HopsSection(model: model)
                        AdditivesSection(model: model)
                        MeasurementSection(model: model)
                        FermentationLogSection(model: model)
                        BottlingSection(model: model)
                        NotesSection(model: model)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .keyboardDoneToolbar()
                } else {
                    ContentUnavailableView(
                        "Geen recept geselecteerd",
                        systemImage: "slider.horizontal.3",
                        description: Text("Kies of maak eerst een brouwsel in het tabblad Recepten.")
                    )
                }
            }
            .navigationTitle(model.selectedRecipe?.name ?? "Recept")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        model.selectedTab = .recipes
                    } label: {
                        Label("Recepten", systemImage: "chevron.left")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        model.createRecipe()
                    } label: {
                        Label("Nieuw", systemImage: "plus")
                    }
                    Button("Gereed") {
                        model.selectedTab = .recipes
                    }
                }
            }
        }
    }
}
