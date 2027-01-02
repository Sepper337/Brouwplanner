import SwiftUI

enum HelpPhase: String, CaseIterable, Identifiable, Hashable {
    case start
    case tools
    case data

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .start:
            return "Start"
        case .tools:
            return "Tools"
        case .data:
            return "Gegevens"
        }
    }

    var systemImage: String {
        switch self {
        case .start:
            return "flag.fill"
        case .tools:
            return "slider.horizontal.3"
        case .data:
            return "externaldrive.fill"
        }
    }

    var item: BrewPhaseItem {
        BrewPhaseItem(id: id, title: title, systemImage: systemImage)
    }

    static var items: [BrewPhaseItem] {
        allCases.map(\.item)
    }
}

@MainActor
struct HelpView: View {
    @ObservedObject var model: AppModel
    @State private var selectedPhaseID = HelpPhase.start.id

    private var selectedPhase: HelpPhase {
        HelpPhase.allCases.first { $0.id == selectedPhaseID } ?? .start
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    BrewHeroCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Hulp die meedenkt")
                                        .font(.title2.weight(.bold))
                                        .foregroundStyle(BrewTheme.onHero)
                                    Text("Start, tools en gegevens in drie duidelijke onderdelen")
                                        .font(.subheadline)
                                        .foregroundStyle(BrewTheme.heroSecondary)
                                }
                                Spacer()
                                BrewIconBadge("questionmark.circle.fill", color: .white, size: 52)
                            }
                            BrewAccessibilityStack(spacing: 8) {
                                BrewInfoBadge("Lokaal en transparant", color: BrewTheme.heroSecondary)
                                BrewInfoBadge("iPhone en iPad", color: BrewTheme.heroSecondary)
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section {
                    BrewPhasePicker(items: HelpPhase.items, selection: $selectedPhaseID)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                }

                phaseSections
            }
            .listStyle(.plain)
            .listRowSeparator(.hidden)
            .brewScrollBackground()
            .brewContentFrame()
            .navigationTitle("Hulp en gegevens")
            .scrollDismissesKeyboard(.interactively)
            .keyboardDoneToolbar()
        }
    }

    @ViewBuilder
    private var phaseSections: some View {
        switch selectedPhase {
        case .start:
            Section {
                BrewCard {
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(Array(Self.steps.enumerated()), id: \.offset) { pair in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(pair.offset + 1)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(BrewTheme.accent)
                                    .clipShape(Circle())
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(pair.element.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(BrewTheme.text)
                                    Text(pair.element.message)
                                        .font(.caption)
                                        .foregroundStyle(BrewTheme.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            } header: {
                BrewSectionHeader("Snel starten", systemImage: "flag.fill")
            }

            Section {
                BrewCard(fill: BrewTheme.greenSoft) {
                    HStack(alignment: .top, spacing: 12) {
                        BrewIconBadge("lock.fill", color: BrewTheme.green)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Jouw gegevens blijven lokaal")
                                .font(.headline)
                                .foregroundStyle(BrewTheme.green)
                            Text("Recepten, metingen, brouwdag- en checklistvoortgang en eigen ingrediënten worden automatisch en alleen op dit apparaat bewaard. Widgets gebruiken een kleine lokale momentopname via de app group. Print of deel de brouwstaat alleen wanneer je dat zelf kiest.")
                                .font(.caption)
                                .foregroundStyle(BrewTheme.text)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            } header: {
                BrewSectionHeader("Privacy en opslag", systemImage: "lock.fill", color: BrewTheme.green)
            }
        case .tools:
            UnitConvertersView()
            Section {
                ForEach(Array(Self.gelatinization.enumerated()), id: \.offset) { pair in
                    LabeledContent(pair.element.0) {
                        Text(pair.element.1)
                            .foregroundStyle(BrewTheme.text)
                    }
                }
            } header: {
                BrewSectionHeader("Verstijfseltemperaturen", systemImage: "thermometer", color: BrewTheme.gold)
            }
        case .data:
            Section {
                BrewCard {
                    VStack(alignment: .leading, spacing: 10) {
                        LabeledContent("Cellen", value: "\(model.engine.cellCount)")
                        LabeledContent("Formules", value: "\(model.engine.formulaCount)")
                        LabeledContent("Named ranges", value: "\(model.engine.data.definedNames.count)")
                        if !model.engine.loadIssues.isEmpty || !model.engine.evaluationIssues.isEmpty {
                            DisclosureGroup("Diagnostiek") {
                                ForEach(model.engine.loadIssues + model.engine.evaluationIssues, id: \.self) { issue in
                                    Text(issue)
                                        .font(.caption)
                                        .foregroundStyle(BrewTheme.red)
                                }
                            }
                        } else {
                            Label("Alle formules zijn geladen", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(BrewTheme.green)
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            } header: {
                BrewSectionHeader("Rekenkern", systemImage: "cpu.fill", color: BrewTheme.blue)
            }

            Section {
                ForEach(model.engine.data.comments) { comment in
                    DisclosureGroup("\(comment.sheet) — \(comment.address)") {
                        Text(comment.text)
                            .font(.subheadline)
                            .foregroundStyle(BrewTheme.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } header: {
                BrewSectionHeader("Oorspronkelijke cel-toelichtingen", systemImage: "doc.text.fill", color: BrewTheme.purple)
            }

            Section {
                ForEach(Array(model.engine.data.validations.enumerated()), id: \.offset) { pair in
                    let validation = pair.element
                    DisclosureGroup("\(validation.sheet) — \(validation.cells)") {
                        VStack(alignment: .leading, spacing: 6) {
                            if !validation.prompt.isEmpty {
                                Text(validation.prompt)
                            }
                            if !validation.error.isEmpty {
                                Text(validation.error)
                                    .foregroundStyle(BrewTheme.secondaryText)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(BrewTheme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } header: {
                BrewSectionHeader("Invoervalidaties", systemImage: "checkmark.shield.fill", color: BrewTheme.green)
            }
        }
    }

    private static let steps = [
        (title: "Maak een brouwsel", message: "Start in Recepten met een nieuwe, lege planner."),
        (title: "Gebruik je iPhone of iPad", message: "Op een compact scherm gebruik je de zes tabs. Op een breed scherm verschijnen dezelfde bestemmingen in de zijbalk. Rotatie, Split View en Slide Over worden ondersteund; grote lettergroottes verminderen het aantal kolommen."),
        (title: "Doorloop de receptfasen", message: "Vul overzicht, ingrediënten, brouwproces en afwerking in je eigen tempo in."),
        (title: "Verken het verwachte smaakprofiel", message: "Open in Bewerken → Overzicht de sectie Voorspeld smaakprofiel. Wissel tussen Smaakwiel, Profiel en Relaties. De visuals gebruiken je recept en zijn indicaties, geen metingen of smaakgaranties. Ontbrekende waarden blijven een streepje."),
        (title: "Volg je brouwdag", message: "Bekijk de tijdlijn met zes stappen in Brouwproces of tik rechtsboven in Bewerken op Brouwdag. Tik een stap opnieuw aan om de markering ongedaan te maken."),
        (title: "Vink de brouwchecklist af", message: "Open Checklist via de tab of zijbalk, of klap de checklist open in Brouwproces. Alle 61 taken tonen hun werkkolom en bewaren voortgang lokaal per recept."),
        (title: "Zet een widget op je beginscherm", message: "Kies een recept en voeg via de widgetgalerij het kleine of medium Brouwplanner-widget toe voor Bewerken, Brouwdag en Brouwstaat."),
        (title: "Print of deel", message: "Open Brouwstaat voor de kerngegevens, AirPrint en de volledige details."),
        (title: "Herken formules", message: "Grijze waarden zijn formules. Gebruik ‘Herstel formule of standaard’ om een toegestane overschrijving ongedaan te maken."),
    ]

    private static let gelatinization = [
        ("Gerst", "60–65 °C"),
        ("Tarwe", "58–64 °C"),
        ("Rogge", "57–70 °C"),
        ("Haver", "53–59 °C"),
        ("Maïs", "62–74 °C"),
        ("Rijst", "68–78 °C"),
    ]
}

@MainActor
struct UnitConvertersView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var fahrenheit = "32"
    @State private var gallons = "1"
    @State private var pounds = "1"
    @State private var ounces = "1"

    var body: some View {
        Section {
            if horizontalSizeClass == .regular {
                BrewAdaptiveGrid(
                    minimumColumnWidth: 320,
                    maximumColumnCount: 2,
                    compactColumnCount: 1,
                    spacing: 12
                ) {
                    converterRows
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            } else {
                converterRows
            }
        } header: {
            BrewSectionHeader("Eenheden omrekenen", systemImage: "arrow.left.and.right", color: BrewTheme.blue)
        }
    }

    @ViewBuilder
    private var converterRows: some View {
        converterRow("Temperatuur (°F)", text: $fahrenheit, result: converted(fahrenheit) { ($0 - 32) * 5 / 9 }, unit: "°C")
        converterRow("Volume (gallon)", text: $gallons, result: converted(gallons) { $0 / 0.26417 }, unit: "L")
        converterRow("Gewicht (lbs)", text: $pounds, result: converted(pounds) { $0 * 0.45359237 }, unit: "kg")
        converterRow("Gewicht (oz)", text: $ounces, result: converted(ounces) { $0 * 28.349523125 }, unit: "g")
    }

    private func converterRow(_ title: String, text: Binding<String>, result: String, unit: String) -> some View {
        BrewAccessibilityStack(spacing: 12) {
            Text(title)
                .foregroundStyle(BrewTheme.text)
            TextField(title, text: text)
                .keyboardType(.numbersAndPunctuation)
                .multilineTextAlignment(.trailing)
                .textInputAutocapitalization(.never)
                .frame(minWidth: 80, maxWidth: 160)
                .frame(minHeight: 44)
                .tint(BrewTheme.accent)
            Text("= \(result) \(unit)")
                .foregroundStyle(BrewTheme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private func converted(_ text: String, using transformation: (Double) -> Double) -> String {
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value.isFinite else {
            return "—"
        }
        let result = transformation(value)
        guard result.isFinite else {
            return "—"
        }
        return String(format: "%.3f", result)
    }
}
