import SwiftUI

@MainActor
struct HelpView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        NavigationStack {
            List {
                Section("Snel starten") {
                    Text("Maak in Recepten een nieuw brouwsel. Vul daarna de recepteditor van boven naar beneden in. Grijze waarden zijn formules; velden met ‘Herstel formule of standaard’ mogen handmatig zijn overschreven.")
                    Text("Alle recepten en metingen worden automatisch en alleen lokaal op deze iPhone bewaard. De brouwstaat kun je via AirPrint printen of delen.")
                }

                UnitConvertersView()

                Section("Verstijfseltemperaturen") {
                    ForEach(Array(Self.gelatinization.enumerated()), id: \.offset) { pair in
                        LabeledContent(pair.element.0, value: pair.element.1)
                    }
                }

                Section("Rekenkern") {
                    LabeledContent("Cellen", value: "\(model.engine.cellCount)")
                    LabeledContent("Formules", value: "\(model.engine.formulaCount)")
                    LabeledContent("Named ranges", value: "\(model.engine.data.definedNames.count)")
                    if !model.engine.loadIssues.isEmpty || !model.engine.evaluationIssues.isEmpty {
                        DisclosureGroup("Diagnostiek") {
                            ForEach(model.engine.loadIssues + model.engine.evaluationIssues, id: \.self) { issue in
                                Text(issue)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                    } else {
                        Label("Alle formules zijn geladen", systemImage: "checkmark.circle")
                            .foregroundStyle(.green)
                    }
                }

                Section("Oorspronkelijke cel-toelichtingen") {
                    ForEach(model.engine.data.comments) { comment in
                        DisclosureGroup("\(comment.sheet) — \(comment.address)") {
                            Text(comment.text)
                                .font(.subheadline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }

                Section("Invoervalidaties") {
                    ForEach(Array(model.engine.data.validations.enumerated()), id: \.offset) { pair in
                        let validation = pair.element
                        DisclosureGroup("\(validation.sheet) — \(validation.cells)") {
                            VStack(alignment: .leading, spacing: 6) {
                                if !validation.prompt.isEmpty {
                                    Text(validation.prompt)
                                }
                                if !validation.error.isEmpty {
                                    Text(validation.error)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .font(.caption)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .navigationTitle("Hulp en gegevens")
        }
    }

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
    @State private var fahrenheit = "32"
    @State private var gallons = "1"
    @State private var pounds = "1"
    @State private var ounces = "1"

    var body: some View {
        Section("Eenheden omrekenen") {
            converterRow("Temperatuur (°F)", text: $fahrenheit, result: converted(fahrenheit) { ($0 - 32) * 5 / 9 }, unit: "°C")
            converterRow("Volume (gallon)", text: $gallons, result: converted(gallons) { $0 / 0.26417 }, unit: "L")
            converterRow("Gewicht (lbs)", text: $pounds, result: converted(pounds) { $0 * 0.45359237 }, unit: "kg")
            converterRow("Gewicht (oz)", text: $ounces, result: converted(ounces) { $0 * 28.349523125 }, unit: "g")
        }
    }

    private func converterRow(_ title: String, text: Binding<String>, result: String, unit: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
            Text("= \(result) \(unit)")
                .foregroundStyle(.secondary)
                .frame(minWidth: 90, alignment: .trailing)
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
