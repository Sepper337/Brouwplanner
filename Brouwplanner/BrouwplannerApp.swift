import SwiftUI

@main
@MainActor
struct BrouwplannerApp: App {
    @StateObject private var model: AppModel

    init() {
        _model = StateObject(wrappedValue: AppModel(widgetSnapshotStore: WidgetSnapshotStore()))
    }

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                .onOpenURL { url in
                    model.open(url: url)
                }
        }
    }
}
