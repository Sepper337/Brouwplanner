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
            BrewChecklistView(model: model)
                .tag(AppTab.checklist)
                .tabItem { Label(AppTab.checklist.title, systemImage: icon(for: .checklist)) }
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
        .fullScreenCover(isPresented: $model.isBrewDayModePresented) {
            BrewDayModeView(model: model)
        }
        .alert(alertTitle, isPresented: Binding(
            get: { model.saveError != nil || model.loadError != nil || model.validationMessage != nil },
            set: { if !$0 { clearAlerts() } }
        )) {
            Button("OK", role: .cancel, action: clearAlerts)
        } message: {
            Text(alertMessage)
        }
    }

    private var alertTitle: String {
        model.saveError != nil || model.loadError != nil ? "Opslag of gegevens" : "Controleer de invoer"
    }

    private var alertMessage: String {
        model.saveError ?? model.loadError ?? model.validationMessage ?? ""
    }

    private func clearAlerts() {
        model.clearMessages()
        model.validationMessage = nil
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
        case .checklist:
            return "checklist.checked"
        case .brewSheet:
            return "printer.fill"
        case .catalog:
            return "leaf.fill"
        case .help:
            return "questionmark.circle.fill"
        }
    }
}
