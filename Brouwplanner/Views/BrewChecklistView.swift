import SwiftUI

private extension BrewChecklistPhase {
    var color: Color {
        switch self {
        case .pre:
            return BrewTheme.accent
        case .mash:
            return BrewTheme.gold
        case .filter:
            return BrewTheme.blue
        case .boil:
            return BrewTheme.accent
        case .ferment:
            return BrewTheme.purple
        case .clean:
            return BrewTheme.green
        }
    }
}

private extension BrewChecklistEquipment {
    var color: Color {
        switch self {
        case .mash:
            return BrewTheme.accent
        case .filter:
            return BrewTheme.blue
        case .sparge:
            return BrewTheme.blue
        case .fermenter:
            return BrewTheme.purple
        case .misc:
            return BrewTheme.green
        }
    }
}

@MainActor
struct BrewChecklistContent: View {
    let completedItemIDs: Set<String>
    let onToggle: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(BrewChecklistPhase.allCases) { phase in
                BrewChecklistPhaseSection(
                    phase: phase,
                    completedItemIDs: completedItemIDs,
                    onToggle: onToggle
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@MainActor
private struct BrewChecklistPhaseSection: View {
    let phase: BrewChecklistPhase
    let completedItemIDs: Set<String>
    let onToggle: (String) -> Void

    private var items: [BrewChecklistItem] {
        BrewChecklistCatalog.items(for: phase)
    }

    private var completedCount: Int {
        items.filter { completedItemIDs.contains($0.id) }.count
    }

    private var progress: Double {
        guard !items.isEmpty else {
            return 0
        }
        return Double(completedCount) / Double(items.count)
    }

    var body: some View {
        BrewCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    BrewIconBadge(phase.systemImage, color: phase.color, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(phase.title)
                            .font(.headline)
                            .foregroundStyle(BrewTheme.text)
                        Text("\(phase.rawValue) · \(items.count) taken")
                            .font(.caption)
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                    Spacer()
                    Text("\(completedCount)/\(items.count)")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(phase.color)
                }
                ProgressView(value: progress)
                    .tint(phase.color)
                ForEach(items) { item in
                    BrewChecklistRow(
                        item: item,
                        completed: completedItemIDs.contains(item.id),
                        onToggle: onToggle
                    )
                    if item.id != items.last?.id {
                        Divider()
                    }
                }
            }
        }
    }
}

@MainActor
private struct BrewChecklistRow: View {
    let item: BrewChecklistItem
    let completed: Bool
    let onToggle: (String) -> Void

    var body: some View {
        Button {
            onToggle(item.id)
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: completed ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(completed ? BrewTheme.green : BrewTheme.secondaryText)
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.subheadline)
                        .foregroundStyle(completed ? BrewTheme.secondaryText : BrewTheme.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Label(item.equipment.shortTitle, systemImage: item.equipment.systemImage)
                        .font(.caption2)
                        .foregroundStyle(item.equipment.color)
                        .lineLimit(1)
                }
                Spacer()
                Text(item.id)
                    .font(.caption2.monospaced())
                    .foregroundStyle(BrewTheme.secondaryText)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(item.title), \(item.equipment.title), \(completed ? "gedaan" : "open")")
        .accessibilityHint(completed ? "Tik om deze taak weer open te zetten" : "Tik om deze taak af te vinken")
    }
}

@MainActor
struct BrewChecklistView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if model.hasSelectedRecipe {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            BrewHeroCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(model.selectedRecipe?.name ?? "Brouwchecklist")
                                        .font(.title2.weight(.bold))
                                        .foregroundStyle(BrewTheme.onHero)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("\(model.brewChecklistCompletedCount) van \(BrewChecklistCatalog.items.count) taken afgerond")
                                        .font(.subheadline)
                                        .foregroundStyle(BrewTheme.heroSecondary)
                                    ProgressView(value: model.brewChecklistProgress)
                                        .tint(BrewTheme.gold)
                                    Text("De rijvolgorde en taken komen uit Algemeenbrouwschema.xlsx. Vink voorbereiding en uitvoering af; tik nogmaals om een markering ongedaan te maken.")
                                        .font(.caption)
                                        .foregroundStyle(BrewTheme.heroSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    BrewInfoBadge("Lokaal per recept bewaard", color: BrewTheme.heroSecondary)
                                }
                            }
                            BrewChecklistContent(
                                completedItemIDs: model.completedBrewChecklistItemIDs,
                                onToggle: model.toggleBrewChecklistItem
                            )
                        }
                        .padding()
                    }
                    .brewScrollBackground()
                } else {
                    BrewEmptyState(
                        systemImage: "checklist",
                        title: "Kies eerst een recept",
                        message: "Open een recept om de brouwchecklist en je lokale voortgang te gebruiken.",
                        actionTitle: "Ga naar recepten",
                        action: { model.selectedTab = .recipes }
                    )
                    .padding()
                }
            }
            .navigationTitle("Brouwchecklist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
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
}
