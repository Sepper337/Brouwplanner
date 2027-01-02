import SwiftUI

@MainActor
struct RecipeEditorView: View {
    @ObservedObject var model: AppModel
    @State private var selectedPhaseID = RecipeEditorPhase.overview.id
    @State private var isBrewChecklistExpanded = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var selectedPhase: RecipeEditorPhase {
        RecipeEditorPhase.allCases.first { $0.id == selectedPhaseID } ?? .overview
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.hasSelectedRecipe {
                    Form {
                        if selectedPhase.showsOverviewSummary {
                            Section {
                                BrewHeroCard {
                                    VStack(alignment: .leading, spacing: 12) {
                                        HStack(alignment: .top, spacing: 12) {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Text(model.selectedRecipe?.name ?? "Recept")
                                                    .font(.title2.weight(.bold))
                                                    .foregroundStyle(BrewTheme.onHero)
                                                    .lineLimit(2)
                                                Text(recipeStyle)
                                                    .font(.subheadline)
                                                    .foregroundStyle(BrewTheme.heroSecondary)
                                                Text("Bijgewerkt \(updatedAt)")
                                                    .font(.caption)
                                                    .foregroundStyle(BrewTheme.heroSecondary)
                                            }
                                            Spacer()
                                            BrewIconBadge("trappist.glass", color: .white, size: 52)
                                        }
                                        BrewInfoBadge("Lokaal bewaard", color: BrewTheme.heroSecondary)
                                    }
                                }
                                .listRowBackground(Color.clear)
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                            }
                        }

                        Section {
                            BrewPhasePicker(items: RecipeEditorPhase.items, selection: $selectedPhaseID)
                                .listRowBackground(Color.clear)
                                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        }

                        if selectedPhase.showsOverviewSummary {
                            Section {
                                BrewAdaptiveGrid(
                                    minimumColumnWidth: 220,
                                    maximumColumnCount: 4,
                                    compactColumnCount: 2,
                                    spacing: 12
                                ) {
                                    BrewMetricCard(
                                        title: "Stamwort",
                                        value: metric(CellKey.planner("E25"), unit: "°P"),
                                        systemImage: "chart.bar.fill",
                                        color: BrewTheme.accent,
                                        cellKey: CellKey.planner("E25")
                                    )
                                    BrewMetricCard(
                                        title: "Begin-SG",
                                        value: metric(CellKey.planner("K12"), multiplier: 0.001, fractionDigits: 3),
                                        systemImage: "drop.fill",
                                        color: BrewTheme.blue,
                                        cellKey: CellKey.planner("K12")
                                    )
                                    BrewMetricCard(
                                        title: "Kookkleur",
                                        value: metric(CellKey.planner("F26"), unit: "EBC"),
                                        systemImage: "circle.fill",
                                        color: BrewTheme.gold,
                                        cellKey: CellKey.planner("F26")
                                    )
                                    BrewMetricCard(
                                        title: "Bitterheid",
                                        value: metric(CellKey.planner("F43"), unit: "IBU"),
                                        systemImage: "leaf.fill",
                                        color: BrewTheme.green,
                                        cellKey: CellKey.planner("F43")
                                    )
                                }
                                .listRowBackground(Color.clear)
                                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            } header: {
                                BrewSectionHeader(
                                    selectedPhase.title,
                                    subtitle: selectedPhase.subtitle,
                                    systemImage: selectedPhase.systemImage,
                                    color: BrewTheme.accent
                                )
                            }
                        } else {
                            Section {
                                BrewSectionHeader(
                                    selectedPhase.title,
                                    subtitle: selectedPhase.subtitle,
                                    systemImage: selectedPhase.systemImage,
                                    color: BrewTheme.accent
                                )
                                .listRowBackground(Color.clear)
                                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            }
                        }

                        phaseSections

                        Section {
                            BrewAccessibilityStack(spacing: 12) {
                                if let previous = selectedPhase.previous {
                                    Button {
                                        selectedPhaseID = previous.id
                                    } label: {
                                        Label("Vorige", systemImage: "chevron.left")
                                    }
                                    .buttonStyle(BrewButtonStyle(kind: .secondary))
                                }
                                if let next = selectedPhase.next {
                                    Button {
                                        selectedPhaseID = next.id
                                    } label: {
                                        Label(next.title, systemImage: "arrow.right")
                                    }
                                    .buttonStyle(BrewButtonStyle(kind: .primary))
                                } else {
                                    Button("Gereed") {
                                        model.selectedTab = .recipes
                                    }
                                    .buttonStyle(BrewButtonStyle(kind: .primary))
                                }
                            }
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 12, trailing: 16))
                        }
                    }
                    .brewScrollBackground()
                    .brewContentFrame(maxWidth: BrewLayout.editorContentWidth)
                    .scrollDismissesKeyboard(.interactively)
                    .keyboardDoneToolbar()
                    .id(selectedPhaseID)
                } else {
                    ScrollView {
                        BrewEmptyState(
                            systemImage: "slider.horizontal.3",
                            title: "Kies eerst een brouwsel",
                            message: "Open een bestaand recept of maak een nieuw brouwsel om de vier receptfasen te gebruiken.",
                            actionTitle: "Ga naar recepten",
                            action: { model.selectedTab = .recipes }
                        )
                        .padding()
                    }
                    .brewScrollBackground()
                    .brewContentFrame(maxWidth: BrewLayout.readingContentWidth)
                }
            }
            .navigationTitle(model.selectedRecipe?.name ?? "Recept")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if horizontalSizeClass != .regular {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            model.selectedTab = .recipes
                        } label: {
                            Label("Recepten", systemImage: "chevron.left")
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.showBrewDayMode()
                    } label: {
                        Label("Brouwdag", systemImage: "flame.fill")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var phaseSections: some View {
        switch selectedPhase {
        case .overview:
            GeneralSection(model: model)
            PredictionSection(model: model)
        case .ingredients:
            FermentablesSection(model: model)
            HopsSection(model: model)
            AdditivesSection(model: model)
        case .process:
            Section {
                BrewProcessTimelineView(model: model)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            } header: {
                BrewSectionHeader(
                    "Procestijdlijn",
                    subtitle: "Van maischen tot bottelen",
                    systemImage: "list.number",
                    color: BrewTheme.accent
                )
            }
            Section {
                DisclosureGroup(isExpanded: $isBrewChecklistExpanded) {
                    BrewChecklistContent(
                        completedItemIDs: model.completedBrewChecklistItemIDs,
                        onToggle: model.toggleBrewChecklistItem
                    )
                    .padding(.top, 8)
                } label: {
                    HStack {
                        Label("Brouwdagchecklist", systemImage: "checklist")
                        Spacer()
                        Text("\(model.brewChecklistCompletedCount)/\(BrewChecklistCatalog.items.count)")
                            .monospacedDigit()
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            } header: {
                BrewSectionHeader(
                    "Brouwdagchecklist",
                    subtitle: "61 taken in zes fasen en vijf werkkolommen",
                    systemImage: "checklist",
                    color: BrewTheme.green
                )
            }
            MashSection(model: model)
            MeasurementSection(model: model)
        case .finish:
            FermentationLogSection(model: model)
            BottlingSection(model: model)
            NotesSection(model: model)
        }
    }

    private var recipeStyle: String {
        let value = model.engine.displayString(forKey: CellKey.planner("A2"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Eigen recept" : value
    }

    private var updatedAt: String {
        guard let date = model.selectedRecipe?.updatedAt else {
            return "nu"
        }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    private func metric(
        _ key: String,
        multiplier: Double = 1,
        fractionDigits: Int = 1,
        unit: String = ""
    ) -> String {
        let value = model.engine.value(forKey: key)
        if case .number(let number) = value, number.isFinite {
            let formatted = String(format: "%.\(fractionDigits)f", number * multiplier)
            return unit.isEmpty ? formatted : "\(formatted) \(unit)"
        }
        let text = value.displayText
        return unit.isEmpty || text.isEmpty ? text : "\(text) \(unit)"
    }
}
