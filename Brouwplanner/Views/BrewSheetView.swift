import SwiftUI
import UIKit

@MainActor
struct BrewSheetView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if model.hasSelectedRecipe {
                    Form {
                        Section("Acties") {
                            Button {
                                printSheet()
                            } label: {
                                Label("Print via AirPrint", systemImage: "printer")
                            }
                            ShareLink(item: BrewSheetText(model: model).make()) {
                                Label("Deel brouwstaat", systemImage: "square.and.arrow.up")
                            }
                        }

                        Section("Kerngegevens") {
                            LabeledContent("Bier", value: model.engine.displayString(forKey: CellKey.planner("A1")))
                            LabeledContent("Gewenste liters", value: model.engine.displayString(forKey: CellKey.planner("B3")) + " L")
                            LabeledContent("Maischwater", value: model.engine.displayString(forKey: CellKey.planner("B28")) + " L")
                            LabeledContent("Spoelwater", value: model.engine.displayString(forKey: CellKey.planner("E33")) + " L")
                            LabeledContent("EBC", value: model.engine.displayString(forKey: CellKey.planner("F26")))
                            LabeledContent("IBU", value: model.engine.displayString(forKey: CellKey.planner("F43")))
                        }

                        Section("Volledige brouwstaat") {
                            Text(BrewSheetText(model: model).make())
                                .font(.system(.caption, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                        }
                    }
                } else {
                    ContentUnavailableView(
                        "Geen brouwstaat beschikbaar",
                        systemImage: "printer",
                        description: Text("Kies eerst een recept.")
                    )
                }
            }
            .navigationTitle("Brouwstaat")
        }
    }

    private func printSheet() {
        let controller = UIPrintInteractionController.shared
        let formatter = UISimpleTextPrintFormatter(text: BrewSheetText(model: model).make())
        formatter.perPage = 54
        controller.printFormatter = formatter
        controller.present(animated: true, completionHandler: nil)
    }
}
