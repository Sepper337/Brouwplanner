import SwiftUI

@MainActor
struct BrewProcessStep: Identifiable {
    let id: String
    let title: String
    let detail: String
    let systemImage: String
    let color: Color

    static func steps(model: AppModel) -> [BrewProcessStep] {
        func text(_ key: String) -> String {
            let value = model.engine.displayString(forKey: key).trimmingCharacters(in: .whitespacesAndNewlines)
            return value.isEmpty ? "—" : value
        }

        func metric(_ key: String, multiplier: Double = 1, digits: Int = 1, unit: String = "") -> String {
            let value = model.engine.value(forKey: key)
            if case .number(let number) = value, number.isFinite {
                let formatted = String(format: "%.\(digits)f", number * multiplier)
                return unit.isEmpty ? formatted : "\(formatted) \(unit)"
            }
            return text(key)
        }

        func date(_ key: String) -> String {
            guard let value = model.date(forKey: key) else {
                return "Datum kiezen"
            }
            return value.formatted(date: .abbreviated, time: .omitted)
        }

        let hopCount = (36...41).filter { row in
            guard let value = model.selectedRecipe?.cells[CellKey.planner("A\(row)")] else {
                return false
            }
            let name = value.text.trimmingCharacters(in: .whitespacesAndNewlines)
            return !name.isEmpty && !name.localizedCaseInsensitiveContains("kies")
        }.count

        return [
            BrewProcessStep(
                id: "mash",
                title: "Maischen",
                detail: "\(metric(CellKey.planner("B28"), unit: "L")) · \(metric(CellKey.planner("D28"), unit: "°C"))",
                systemImage: "flame.fill",
                color: BrewTheme.accent
            ),
            BrewProcessStep(
                id: "sparge",
                title: "Filterspoelen",
                detail: "\(metric(CellKey.planner("E33"), unit: "L")) · \(metric(CellKey.planner("B33"), unit: "°C"))",
                systemImage: "drop.fill",
                color: BrewTheme.blue
            ),
            BrewProcessStep(
                id: "boil",
                title: "Hop & koken",
                detail: "\(hopCount) hopgiften · \(metric(CellKey.planner("K4"), unit: "min"))",
                systemImage: "leaf.fill",
                color: BrewTheme.green
            ),
            BrewProcessStep(
                id: "chill",
                title: "Koelen",
                detail: "\(metric(CellKey.planner("L47"), unit: "L")) · SG \(metric(CellKey.planner("D47"), multiplier: 0.001, digits: 3))",
                systemImage: "snowflake",
                color: BrewTheme.blue
            ),
            BrewProcessStep(
                id: "ferment",
                title: "Gisten",
                detail: "\(metric(CellKey.brewTable("K39"))) / \(metric(CellKey.brewTable("K40"), unit: "°C"))",
                systemImage: "circle.fill",
                color: BrewTheme.purple
            ),
            BrewProcessStep(
                id: "bottle",
                title: "Bottelen",
                detail: "\(metric(CellKey.planner("E53"), unit: "°C")) · \(date(CellKey.planner("K2")))",
                systemImage: "checkmark.circle.fill",
                color: BrewTheme.gold
            ),
        ]
    }
}

@MainActor
struct BrewProcessTimelineView: View {
    let model: AppModel
    let completedStepIDs: Set<String>
    let onToggle: ((String) -> Void)?

    init(
        model: AppModel,
        completedStepIDs: Set<String> = [],
        onToggle: ((String) -> Void)? = nil
    ) {
        self.model = model
        self.completedStepIDs = completedStepIDs
        self.onToggle = onToggle
    }

    var body: some View {
        let steps = BrewProcessStep.steps(model: model)
        VStack(spacing: 10) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { pair in
                let step = pair.element
                let completed = completedStepIDs.contains(step.id)
                if let onToggle {
                    Button {
                        onToggle(step.id)
                    } label: {
                        stepRow(for: step, completed: completed)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(completed ? "Tik om de voltooiing ongedaan te maken" : "Tik om deze stap voltooid te markeren")
                } else {
                    stepRow(for: step, completed: completed)
                }
                if pair.offset + 1 < steps.count {
                    Divider()
                        .padding(.leading, 44)
                }
            }
        }
    }

    private func stepRow(for step: BrewProcessStep, completed: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(completed ? BrewTheme.green : step.color.opacity(0.14))
                Image(systemName: completed ? "checkmark" : step.systemImage)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(completed ? Color.white : step.color)
            }
            .frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(step.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BrewTheme.text)
                Text(step.detail)
                    .font(.caption)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if completed {
                Text("Gedaan")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(BrewTheme.green)
            }
        }
        .contentShape(Rectangle())
        .frame(minHeight: 44, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(step.title), \(step.detail), \(completed ? "voltooid" : "niet voltooid")")
    }
}

@MainActor
struct BrewDayModeView: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        NavigationStack {
            Group {
                if model.hasSelectedRecipe {
                    GeometryReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 18) {
                                BrewHeroCard {
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text(model.selectedRecipe?.name ?? "Brouwdag")
                                            .font(.title2.weight(.bold))
                                            .foregroundStyle(BrewTheme.onHero)
                                        Text("\(completedCount) van \(steps.count) stappen voltooid")
                                            .font(.subheadline)
                                            .foregroundStyle(BrewTheme.heroSecondary)
                                        ProgressView(value: progress)
                                            .tint(BrewTheme.gold)
                                    }
                                }

                                if usesSideBySideLayout(width: proxy.size.width) {
                                    HStack(alignment: .top, spacing: 20) {
                                        timelineCard
                                            .frame(maxWidth: .infinity)
                                        actionPanel(isSideBySide: true)
                                            .frame(width: 320)
                                    }
                                } else {
                                    VStack(alignment: .leading, spacing: 18) {
                                        timelineCard
                                        actionPanel(isSideBySide: false)
                                    }
                                }
                            }
                            .brewPagePadding()
                        }
                        .brewScrollBackground()
                        .brewContentFrame()
                    }
                } else {
                    BrewEmptyState(
                        systemImage: "flame.fill",
                        title: "Kies eerst een recept",
                        message: "Open een recept om de brouwdagmodus te gebruiken.",
                        actionTitle: "Ga naar recepten",
                        action: {
                            model.selectedTab = .recipes
                            dismiss()
                        }
                    )
                    .padding()
                    .brewContentFrame(maxWidth: BrewLayout.readingContentWidth)
                }
            }
            .navigationTitle("Brouwdag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Sluit") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func usesSideBySideLayout(width: CGFloat) -> Bool {
        return horizontalSizeClass == .regular
            && width.isFinite
            && width >= BrewLayout.sideBySideMinimumWidth
            && !BrewLayout.prefersSingleColumn(for: dynamicTypeSize)
    }

    private var timelineCard: some View {
        BrewProcessTimelineView(
            model: model,
            completedStepIDs: completedStepIDs,
            onToggle: model.toggleBrewDayStep
        )
        .padding()
        .background(BrewTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: BrewTheme.cornerRadius, style: .continuous))
    }

    @ViewBuilder
    private func actionPanel(isSideBySide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let nextStep {
                Button("Markeer \(nextStep.title) als gedaan") {
                    model.toggleBrewDayStep(nextStep.id)
                }
                .buttonStyle(BrewButtonStyle(kind: .primary))
            } else {
                Label("Alle stappen zijn voltooid", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(BrewTheme.green)
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            Button("Open checklist") {
                model.selectedTab = .checklist
                dismiss()
            }
            .buttonStyle(BrewButtonStyle(kind: .secondary))

            Button("Open brouwstaat") {
                model.selectedTab = .brewSheet
                dismiss()
            }
            .buttonStyle(BrewButtonStyle(kind: .secondary))
        }
        .padding(isSideBySide ? 16 : 0)
        .background(isSideBySide ? BrewTheme.surface : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: BrewTheme.cornerRadius, style: .continuous))
    }

    private var steps: [BrewProcessStep] {
        BrewProcessStep.steps(model: model)
    }

    private var completedStepIDs: Set<String> {
        Set(model.selectedRecipe?.completedBrewDayStepIDs ?? [])
    }

    private var completedCount: Int {
        steps.filter { completedStepIDs.contains($0.id) }.count
    }

    private var progress: Double {
        guard !steps.isEmpty else {
            return 0
        }
        return Double(completedCount) / Double(steps.count)
    }

    private var nextStep: BrewProcessStep? {
        steps.first { !completedStepIDs.contains($0.id) }
    }
}
