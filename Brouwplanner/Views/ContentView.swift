import SwiftUI

@MainActor
struct ContentView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        TabView(selection: $model.selectedTab) {
            RecipeListView(model: model)
                .tag(AppTab.recipes)
                .tabItem { Label(AppTab.recipes.title, systemImage: icon(for: .recipes)) }
            RecipeEditorView(model: model)
                .tag(AppTab.recipe)
                .tabItem { Label(AppTab.recipe.title, systemImage: icon(for: .recipe)) }
            BrewSheetView(model: model)
                .tag(AppTab.brewSheet)
                .tabItem { Label(AppTab.brewSheet.title, systemImage: icon(for: .brewSheet)) }
            CatalogView(model: model)
                .tag(AppTab.catalog)
                .tabItem { Label(AppTab.catalog.title, systemImage: icon(for: .catalog)) }
            HelpView(model: model)
                .tag(AppTab.help)
                .tabItem { Label(AppTab.help.title, systemImage: icon(for: .help)) }
        }
        .tint(BrewTheme.accent)
        .background(BrewTheme.background)
        .alert("Opslag of gegevens", isPresented: Binding(
            get: { model.saveError != nil || model.loadError != nil },
            set: { if !$0 { model.clearMessages() } }
        )) {
            Button("OK", role: .cancel) {
                model.clearMessages()
            }
        } message: {
            Text(model.saveError ?? model.loadError ?? "")
        }
        .alert("Controleer de invoer", isPresented: Binding(
            get: { model.validationMessage != nil },
            set: { if !$0 { model.validationMessage = nil } }
        )) {
            Button("OK", role: .cancel) {
                model.validationMessage = nil
            }
        } message: {
            Text(model.validationMessage ?? "")
        }
    }

    private func icon(for tab: AppTab) -> String {
        guard model.selectedTab == tab else {
            return tab.systemImage
        }
        switch tab {
        case .recipes:
            return "books.vertical.fill"
        case .recipe:
            return "slider.horizontal.3"
        case .brewSheet:
            return "printer.fill"
        case .catalog:
            return "leaf.fill"
        case .help:
            return "questionmark.circle.fill"
        }
    }
}
