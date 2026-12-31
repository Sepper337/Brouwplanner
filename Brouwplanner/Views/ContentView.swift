import SwiftUI

@MainActor
struct ContentView: View {
    @ObservedObject var model: AppModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        brewDayPresentation(for: navigationContent)
            .tint(BrewTheme.accent)
            .background(BrewTheme.background)
            .alert(alertTitle, isPresented: Binding(
                get: { model.saveError != nil || model.loadError != nil || model.validationMessage != nil },
                set: { if !$0 { clearAlerts() } }
            )) {
            Button("OK", role: .cancel, action: clearAlerts)
        } message: {
            Text(alertMessage)
        }
    }

    @ViewBuilder
    private var navigationContent: some View {
        if horizontalSizeClass == .regular {
            regularNavigation
        } else {
            compactNavigation
        }
    }

    @ViewBuilder
    private func brewDayPresentation<Content: View>(for content: Content) -> some View {
        if horizontalSizeClass == .regular {
            content.sheet(isPresented: $model.isBrewDayModePresented) {
                BrewDayModeView(model: model)
                    .presentationBackground(BrewTheme.background)
            }
        } else {
            content.fullScreenCover(isPresented: $model.isBrewDayModePresented) {
                BrewDayModeView(model: model)
            }
        }
    }

    private var compactNavigation: some View {
        TabView(selection: $model.selectedTab) {
            destination(for: .recipes)
                .tag(AppTab.recipes)
                .tabItem { Label(AppTab.recipes.title, systemImage: icon(for: .recipes)) }
            destination(for: .recipe)
                .tag(AppTab.recipe)
                .tabItem { Label(AppTab.recipe.title, systemImage: icon(for: .recipe)) }
            destination(for: .checklist)
                .tag(AppTab.checklist)
                .tabItem { Label(AppTab.checklist.title, systemImage: icon(for: .checklist)) }
            destination(for: .brewSheet)
                .tag(AppTab.brewSheet)
                .tabItem { Label(AppTab.brewSheet.title, systemImage: icon(for: .brewSheet)) }
            destination(for: .catalog)
                .tag(AppTab.catalog)
                .tabItem { Label(AppTab.catalog.title, systemImage: icon(for: .catalog)) }
            destination(for: .help)
                .tag(AppTab.help)
                .tabItem { Label(AppTab.help.title, systemImage: icon(for: .help)) }
        }
    }

    private var regularNavigation: some View {
        NavigationSplitView(selection: splitViewSelection) {
            List(selection: splitViewSelection) {
                ForEach(AppTab.allCases) { tab in
                    NavigationLink(value: tab) {
                        Label(tab.title, systemImage: icon(for: tab))
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Brouwplanner")
            .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 340)
        } detail: {
            destination(for: model.selectedTab)
        }
        .navigationSplitViewStyle(.balanced)
    }

    private var splitViewSelection: Binding<AppTab?> {
        Binding(
            get: { model.selectedTab },
            set: { newValue in
                if let newValue {
                    model.selectedTab = newValue
                }
            }
        )
    }

    @ViewBuilder
    private func destination(for tab: AppTab) -> some View {
        switch tab {
        case .recipes:
            RecipeListView(model: model)
        case .recipe:
            RecipeEditorView(model: model)
        case .checklist:
            BrewChecklistView(model: model)
        case .brewSheet:
            BrewSheetView(model: model)
        case .catalog:
            CatalogView(model: model)
        case .help:
            HelpView(model: model)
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
