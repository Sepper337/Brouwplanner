import SwiftUI
import UIKit

@MainActor
struct BrewSheetView: View {
    @ObservedObject var model: AppModel

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            Group {
                if model.hasSelectedRecipe {
                    Form {
                        Section {
                            BrewHeroCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(model.engine.displayString(forKey: CellKey.planner("A1")))
                                                .font(.title2.weight(.bold))
                                                .foregroundStyle(BrewTheme.onHero)
                                                .lineLimit(2)
                                            Text(model.engine.displayString(forKey: CellKey.planner("B3")) + " liter")
                                                .font(.subheadline)
                                                .foregroundStyle(BrewTheme.heroSecondary)
                                        }
                                        Spacer()
                                        BrewIconBadge("printer.fill", color: .white, size: 52)
                                    }
                                    BrewInfoBadge("Klaar voor de brouwdag", systemImage: "checkmark.circle.fill", color: BrewTheme.heroSecondary)
                                }
                            }
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        }

                        Section {
                            Button {
                                printSheet()
                            } label: {
                                Label("Print via AirPrint", systemImage: "printer")
                            }
                            .buttonStyle(BrewButtonStyle(kind: .primary))
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            ShareLink(item: BrewSheetText(model: model).make()) {
                                Label("Deel brouwstaat", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(BrewButtonStyle(kind: .secondary))
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        } header: {
                            BrewSectionHeader("Acties", systemImage: "square.and.arrow.up.fill")
                        }

                        Section {
                            LazyVGrid(columns: columns, spacing: 12) {
                                BrewMetricCard(
                                    title: "Maischwater",
                                    value: metric(CellKey.planner("B28"), unit: "L"),
                                    systemImage: "drop.fill",
                                    color: BrewTheme.blue,
                                    cellKey: CellKey.planner("B28")
                                )
                                BrewMetricCard(
                                    title: "Spoelwater",
                                    value: metric(CellKey.planner("E33"), unit: "L"),
                                    systemImage: "drop.fill",
                                    color: BrewTheme.green,
                                    cellKey: CellKey.planner("E33")
                                )
                                BrewMetricCard(
                                    title: "Bitterheid",
                                    value: metric(CellKey.planner("F43"), unit: "IBU"),
                                    systemImage: "leaf.fill",
                                    color: BrewTheme.accent,
                                    cellKey: CellKey.planner("F43")
                                )
                                BrewMetricCard(
                                    title: "Kookkleur",
                                    value: metric(CellKey.planner("F26"), unit: "EBC"),
                                    systemImage: "circle.fill",
                                    color: BrewTheme.gold,
                                    cellKey: CellKey.planner("F26")
                                )
                            }
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        } header: {
                            BrewSectionHeader("Kerngegevens", systemImage: "chart.bar.fill", color: BrewTheme.blue)
                        }

                        Section {
                            DisclosureGroup("Volledige brouwstaat") {
                                Text(BrewSheetText(model: model).make())
                                    .font(.system(.caption, design: .monospaced))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .textSelection(.enabled)
                                    .padding(12)
                                    .background(BrewTheme.surfaceAlt)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .foregroundStyle(BrewTheme.text)
                        } header: {
                            BrewSectionHeader("Details", subtitle: "Open alleen als je alles wilt zien", systemImage: "doc.text.fill", color: BrewTheme.purple)
                        }
                    }
                    .brewScrollBackground()
                    .scrollDismissesKeyboard(.interactively)
                    .keyboardDoneToolbar()
                } else {
                    ScrollView {
                        BrewEmptyState(
                            systemImage: "printer.fill",
                            title: "Nog geen brouwstaat",
                            message: "Kies eerst een recept. Daarna vind je hier de kerngegevens, AirPrint en deelacties.",
                            actionTitle: "Kies een recept",
                            action: { model.selectedTab = .recipes }
                        )
                        .padding()
                    }
                    .brewScrollBackground()
                }
            }
            .navigationTitle("Brouwstaat")
        }
    }

    private func metric(_ key: String, unit: String = "") -> String {
        let value = model.engine.value(forKey: key)
        if case .number(let number) = value, number.isFinite {
            let formatted = String(format: "%.1f", number)
            return unit.isEmpty ? formatted : "\(formatted) \(unit)"
        }
        let text = value.displayText
        return unit.isEmpty || text.isEmpty ? text : "\(text) \(unit)"
    }

    private func printSheet() {
        let controller = UIPrintInteractionController.shared
        let formatter = UISimpleTextPrintFormatter(text: BrewSheetText(model: model).make())
        controller.printFormatter = formatter
        controller.present(animated: true, completionHandler: nil)
    }
}
