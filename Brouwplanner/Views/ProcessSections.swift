import SwiftUI

@MainActor
struct HopsSection: View {
    let model: AppModel

    var body: some View {
        Section("Hop en bitterheid") {
            BrewFormGrid(minimumColumnWidth: 340) {
                ForEach(36...41, id: \.self) { row in
                    DisclosureGroup("Hopgift \(row - 35)") {
                        CellPicker("Hopsoort", key: CellKey.planner("A\(row)"), model: model, options: model.hopOptions)
                        CellPicker("Vorm", key: CellKey.planner("B\(row)"), model: model, options: WorkbookOptions.hopForms)
                        CellNumberField("Hoeveelheid (g)", key: CellKey.planner("C\(row)"), model: model)
                        CellNumberField("Alfazuur (%)", key: CellKey.planner("D\(row)"), model: model)
                        ResetCellButton(key: CellKey.planner("D\(row)"), model: model)
                        LabeledContent("Toevoegmoment") {
                            TextField("minuten, FWH, koud of gistvat", text: model.flexibleBinding(forKey: CellKey.planner("E\(row)")))
                                .multilineTextAlignment(.trailing)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.sentences)
                        }
                        CellValue("Bitterheid", key: CellKey.planner("F\(row)"), model: model, unit: "IBU")
                        CellValue("Gecorrigeerd tijdstip", key: CellKey.planner("P\(row)"), model: model, unit: "min")
                        CellValue("Bitterfactor", key: CellKey.planner("Q\(row)"), model: model, fractionDigits: 4)
                        CellValue("Water in hop", key: CellKey.planner("O\(row)"), model: model, unit: "L")
                    }
                }
            }
            CellValue("Totale bitterheid", key: CellKey.planner("F43"), model: model, unit: "IBU")
            Text("FWH = first wort hopping. ‘koud’ staat voor koudhoppen; je kunt ook ‘gistvat’ invoeren. Een getal is het aantal minuten na de start van het koken.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        Section("Geïsomeriseerd hopextract") {
            BrewFormGrid(minimumColumnWidth: 300) {
                CellNumberField("Hoeveelheid (g)", key: CellKey.planner("C42"), model: model)
                CellNumberField("Alfazuur (%)", key: CellKey.planner("D42"), model: model)
                CellValue("Bitterheid", key: CellKey.planner("F42"), model: model, unit: "IBU")
            }
            Text("Bij toevoeging tijdens bottelen nooit onder 18 °C vermengen. Doe eerst een smaakproef.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

@MainActor
struct AdditivesSection: View {
    let model: AppModel

    var body: some View {
        Section("Kruiden, brouwzouten en additieven") {
            BrewFormGrid(minimumColumnWidth: 340) {
                ForEach(35...43, id: \.self) { row in
                    DisclosureGroup("Additief \(row - 34)") {
                        CellPicker("Additief", key: CellKey.planner("G\(row)"), model: model, options: model.additiveOptions)
                        CellNumberField("Hoeveelheid", key: CellKey.planner("J\(row)"), model: model)
                        LabeledContent("Na aantal minuten") {
                            TextField("minuten", text: model.flexibleBinding(forKey: CellKey.planner("L\(row)")))
                                .keyboardType(.numbersAndPunctuation)
                                .multilineTextAlignment(.trailing)
                                .textInputAutocapitalization(.never)
                        }
                        CellValue("Eenheid", key: CellKey.planner("K\(row)"), model: model)
                        CellTextBlock("Advies", key: CellKey.planner("AA\(row)"), model: model)
                    }
                }
            }
            BrewFormGrid(minimumColumnWidth: 320) {
                CellNumberField("Gemeten pH einde koken", key: CellKey.planner("B44"), model: model)
                CellNumberField("Toegepaste vergistingstemperatuur (°C)", key: CellKey.planner("I44"), model: model)
                CellValue("Advies vergistingstemperatuur", key: CellKey.planner("C44"), model: model, unit: "°C")
            }
            Text("Advies: houd de pH aan het einde van het koken bij voorkeur tussen 5,1 en 5,4.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

@MainActor
struct MeasurementSection: View {
    let model: AppModel

    var body: some View {
        Section("Metingen na koelen") {
            BrewFormGrid(minimumColumnWidth: 320) {
                CellPicker("Meeteenheid beginwort", key: CellKey.planner("B47"), model: model, options: WorkbookOptions.measurementUnits)
                CellNumberField("Gemeten waarde", key: CellKey.planner("C47"), model: model)
                CellNumberField("Toegevoegde liters", key: CellKey.planner("H46"), model: model)
                CellNumberField("Bekomen liters", key: CellKey.planner("L47"), model: model)
                ResetCellButton(key: CellKey.planner("L47"), model: model)
                CellValue("Begin-SG", key: CellKey.planner("D47"), model: model, multiplier: 0.001, fractionDigits: 3)
                CellValue("Begin-°Plato", key: CellKey.planner("E47"), model: model, unit: "°P")
                CellValue("Begin-Brix", key: CellKey.planner("G47"), model: model, unit: "°Bx")
                CellValue("Omgerekende SG", key: CellKey.planner("L46"), model: model, multiplier: 0.001, fractionDigits: 3)
                CellValue("Reëel restextract", key: CellKey.planner("J46"), model: model, unit: "°P")
                CellValue("Brouwzaalrendement", key: CellKey.planner("K51"), model: model, unit: "%", multiplier: 100)
            }
        }

        Section("Giststarter") {
            BrewFormGrid(minimumColumnWidth: 300) {
                CellValue("Gisttype volgens tabel", key: CellKey.planner("L16"), model: model)
                CellNumberField("Startervolume (L)", key: CellKey.planner("L20"), model: model)
                ResetCellButton(key: CellKey.planner("L20"), model: model)
                CellValue("Benodigde gist", key: CellKey.planner("K16"), model: model)
            }
            CellTextBlock("Instructie", key: CellKey.planner("J17"), model: model)
            CellTextBlock("Rehydratatie of opkweken", key: CellKey.planner("K18"), model: model)
            CellTextBlock("Moutextract of gistvoeding", key: CellKey.planner("J19"), model: model)
            CellTextBlock("Water", key: CellKey.planner("J20"), model: model)
        }

        Section("Metingen na hoofdgisting") {
            BrewFormGrid(minimumColumnWidth: 320) {
                CellNumberField("SG of °P bij hevelen", key: CellKey.planner("D48"), model: model)
                CellNumberField("Lageringstemperatuur (°C)", key: CellKey.planner("H48"), model: model)
                CellDatePicker("Heveldatum", key: CellKey.planner("K48"), model: model)
                CellPicker("Meetinstrument eindmeting", key: CellKey.planner("C49"), model: model, options: WorkbookOptions.measurementInstruments)
                CellPicker("Meeteenheid eindmeting", key: CellKey.planner("H49"), model: model, options: WorkbookOptions.measurementUnits)
                CellNumberField("Afgelezen eindwaarde", key: CellKey.planner("L49"), model: model)
                CellValue("Alcohol per gewicht", key: CellKey.planner("E50"), model: model, unit: "%")
                CellValue("Bottelsuiker volgens alcohol", key: CellKey.planner("F50"), model: model, unit: "g/L")
                CellValue("Eind-°Plato", key: CellKey.planner("G50"), model: model, unit: "°P")
                CellValue("Eind-Brix", key: CellKey.planner("H50"), model: model, unit: "°Bx")
                CellValue("Eind-SG", key: CellKey.planner("K50"), model: model, multiplier: 0.001, fractionDigits: 3)
                CellValue("Bottelsuiker volgens kleur", key: CellKey.planner("L50"), model: model, unit: "g/L")
                CellValue("Schijnbare vergistingsgraad", key: CellKey.planner("B52"), model: model, unit: "%", multiplier: 100)
                CellValue("Werkelijke vergistingsgraad", key: CellKey.planner("F52"), model: model, unit: "%", multiplier: 100)
                CellValue("Alcohol na lagering", key: CellKey.planner("G52"), model: model, unit: "%", multiplier: 100)
                CellValue("Niet vergiste suiker", key: CellKey.planner("L52"), model: model, unit: "g/L")
            }
            CellTextBlock("Conversie °Plato", key: CellKey.planner("B51"), model: model)
            CellTextBlock("Gecorrigeerde SG bij refractometer", key: CellKey.planner("D51"), model: model)
            Text("Gebruik voor een refractometermeting na vergisting helder, uitgegist bier.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

@MainActor
struct FermentationLogSection: View {
    let model: AppModel
    @State private var measurementDate = Date()
    @State private var sgText = ""
    @State private var temperatureText = ""

    var body: some View {
        Section {
            FermentationTrendView(measurements: measurements)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
        } header: {
            BrewSectionHeader(
                "Vergistingstrend",
                subtitle: "Vergelijk SG en temperatuur over je metingen",
                systemImage: "chart.line.uptrend.xyaxis",
                color: BrewTheme.blue
            )
        }

        Section {
            BrewFormGrid(minimumColumnWidth: 260, maximumColumnCount: 3) {
                DatePicker("Meetdatum", selection: $measurementDate, displayedComponents: .date)
                TextField("SG (bijvoorbeeld 1.020)", text: $sgText)
                    .keyboardType(.numbersAndPunctuation)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Temperatuur in °C (optioneel)", text: $temperatureText)
                    .keyboardType(.numbersAndPunctuation)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            Button("Meting toevoegen") {
                if model.addFermentationMeasurement(
                    date: measurementDate,
                    sgText: sgText,
                    temperatureText: temperatureText
                ) {
                    measurementDate = Date()
                    sgText = ""
                    temperatureText = ""
                }
            }
            .buttonStyle(BrewButtonStyle(kind: .primary))
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
        } header: {
            BrewSectionHeader("Meting toevoegen", systemImage: "plus.circle.fill", color: BrewTheme.accent)
        }

        if !measurements.isEmpty {
            Section("Opgeslagen metingen") {
                ForEach(measurements) { measurement in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(measurement.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(BrewTheme.text)
                        Text("SG \(String(format: "%.3f", measurement.specificGravity))")
                            .font(.caption)
                            .foregroundStyle(BrewTheme.secondaryText)
                        if let temperature = measurement.temperature {
                            Text(String(format: "%.1f °C", temperature))
                                .font(.caption)
                                .foregroundStyle(BrewTheme.secondaryText)
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            model.deleteFermentationMeasurement(measurement.id)
                        } label: {
                            Label("Verwijder", systemImage: "trash")
                        }
                    }
                }
            }
        }

        Section("Brouwlogboek op de brouwstaat") {
            BrewFormGrid(minimumColumnWidth: 320) {
                CellTextField("Datum giststarter", key: CellKey.brewTable("E11"), model: model)
                CellNumberField("Gistingstemperatuur 1 (°C)", key: CellKey.brewTable("K39"), model: model)
                CellNumberField("Gistingstemperatuur 2 (°C)", key: CellKey.brewTable("K40"), model: model)
                CellDatePicker("Datum toevoegen gist", key: CellKey.brewTable("K41"), model: model)
                CellDatePicker("Einde hoofdgisting", key: CellKey.brewTable("K42"), model: model)
                CellDatePicker("Einde nagisting", key: CellKey.brewTable("K43"), model: model)
                CellNumberField("Lageringstemperatuur (°C)", key: CellKey.brewTable("K44"), model: model)
                CellNumberField("Eind-SG op brouwstaat", key: CellKey.brewTable("K45"), model: model)
                CellValue("Berekende alcohol na gisting", key: CellKey.planner("G52"), model: model, unit: "%", multiplier: 100)
                CellValue("Berekende alcohol op fles", key: CellKey.planner("B56"), model: model, unit: "%", multiplier: 100)
            }
        }
    }

    private var measurements: [FermentationMeasurement] {
        model.selectedRecipe?.fermentationMeasurements.sorted { $0.date < $1.date } ?? []
    }
}

@MainActor
struct BottlingSection: View {
    let model: AppModel

    var body: some View {
        Section("Bottelen volgens de planner") {
            BrewFormGrid(minimumColumnWidth: 320) {
                CellNumberField("Temperatuur hergisting (°C)", key: CellKey.planner("E53"), model: model)
                CellNumberField("Duur hergisting", key: CellKey.planner("H53"), model: model)
                CellPicker("Bottelgist", key: CellKey.planner("K53"), model: model, options: model.yeastOptions)
                CellPicker("Suikersoort", key: CellKey.planner("B54"), model: model, options: WorkbookOptions.bottlingSugars)
                CellPicker("Zelf bottelsuiker opgeven", key: CellKey.planner("G54"), model: model, options: WorkbookOptions.yesNo)
                CellNumberField("Zelf opgegeven suiker (g/L)", key: CellKey.planner("K54"), model: model)
                CellValue("Adviessuiker", key: CellKey.planner("B53"), model: model, unit: "g/L")
                CellValue("Finale suikergift", key: CellKey.planner("B55"), model: model, unit: "g/L")
                CellValue("Totale suikergift", key: CellKey.planner("D55"), model: model, unit: "g")
                CellValue("Gecorrigeerd voor restsuiker", key: CellKey.planner("F55"), model: model, unit: "g/L")
                CellValue("Gecorrigeerde totale gift", key: CellKey.planner("I55"), model: model, unit: "g")
                CellValue("Alcohol op fles", key: CellKey.planner("B56"), model: model, unit: "%", multiplier: 100)
                CellDateValue(title: "Minstens houdbaar tot", key: CellKey.planner("E56"), model: model)
            }
        }

        Section("Bottelgegevens op de brouwstaat") {
            BrewFormGrid(minimumColumnWidth: 320) {
                CellNumberField("Te bottelen liters", key: CellKey.brewTable("K50"), model: model)
                CellNumberField("Bottelsuiker (g/L)", key: CellKey.brewTable("J51"), model: model)
                CellValue("Totale bottelsuiker", key: CellKey.brewTable("K51"), model: model, unit: "g")
                CellPicker("Bottelgist op brouwstaat", key: CellKey.brewTable("K52"), model: model, options: model.yeastOptions)
                CellDatePicker("Botteldatum op brouwstaat", key: CellKey.brewTable("J53"), model: model)
            }
        }

        Section("Flesvoorraad") {
            BrewFormGrid(minimumColumnWidth: 320) {
                ForEach(49...53, id: \.self) { row in
                    DisclosureGroup("Flesformaat \(model.engine.displayString(forKey: CellKey.brewTable("E\(row)"))) L") {
                        CellNumberField("Aantal flessen", key: CellKey.brewTable("B\(row)"), model: model)
                        CellValue("Inhoud", key: CellKey.brewTable("E\(row)"), model: model, unit: "L")
                        CellValue("Totaal bier", key: CellKey.brewTable("F\(row)"), model: model, unit: "L")
                    }
                }
            }
            CellValue("Overschot na bottelen", key: CellKey.brewTable("F54"), model: model, unit: "L")
        }
    }
}

@MainActor
struct NotesSection: View {
    let model: AppModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        Section("Notities") {
            TextEditor(text: model.textBinding(forKey: CellKey.planner("A59")))
                .scrollDismissesKeyboard(.interactively)
                .frame(minHeight: horizontalSizeClass == .regular ? 220 : 140)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(.quaternary))
            DisclosureGroup("Extra notitieregels") {
                ForEach(60...67, id: \.self) { row in
                    CellTextField("Notitie \(row - 59)", key: CellKey.planner("A\(row)"), model: model, axis: .vertical)
                }
            }
            Text("Notities worden samen met het recept lokaal bewaard.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
