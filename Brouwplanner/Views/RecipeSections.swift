import SwiftUI

@MainActor
struct GeneralSection: View {
    let model: AppModel

    var body: some View {
        Section("Bier en brouwdata") {
            BrewFormGrid(minimumColumnWidth: 340) {
                CellTextField("Naam bier", key: CellKey.planner("A1"), model: model)
                CellTextField("Type bier", key: CellKey.planner("A2"), model: model)
                CellTextField("Thuisbrouwerij", key: CellKey.brewTable("B2"), model: model)
                CellDatePicker("Brouwdatum", key: CellKey.planner("K1"), model: model)
                CellDatePicker(
                    "Botteldatum",
                    key: CellKey.planner("K2"),
                    model: model,
                    brewDate: model.date(forKey: CellKey.planner("K1")) ?? Date(),
                    helperText: "Kies een datum na de brouwdatum; dezelfde dag is niet toegestaan."
                )
                CellNumberField("Gewenste liters bier (L)", key: CellKey.planner("B3"), model: model)
                CellPicker("Hoofdgist", key: CellKey.planner("D3"), model: model, options: model.yeastOptions)
            }
            CellTextBlock("Gistinformatie", key: CellKey.planner("G3"), model: model)
        }

        Section("Installatie en maisch") {
            BrewFormGrid(minimumColumnWidth: 340) {
                CellNumberField("Vast verlies installatie (L)", key: CellKey.planner("B4"), model: model)
                CellNumberField("Ketelinvloed", key: CellKey.planner("G4"), model: model)
                CellNumberField("Totale kooktijd (min)", key: CellKey.planner("K4"), model: model)
                CellNumberField("Beslagdikte (L/kg)", key: CellKey.planner("G1"), model: model)
                LabeledContent("Extractefficiëntie") {
                    HStack {
                        TextField("Extractefficiëntie", text: model.percentageBinding(forKey: CellKey.planner("G2")))
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                            .frame(minWidth: 90)
                        Text("%")
                    }
                }
                CellValue("Rendement na beslagcorrectie", key: CellKey.planner("G6"), model: model, unit: "%", multiplier: 100)
                CellNumberField("Verdamping per uur (%)", key: CellKey.planner("H5"), model: model)
                CellPicker("Maischprofiel", key: CellKey.planner("B5"), model: model, options: WorkbookOptions.mashProfiles)
                CellPicker("Eiwitrust", key: CellKey.planner("E5"), model: model, options: WorkbookOptions.yesNo)
                CellNumberField("Opslagtemperatuur mout (°C)", key: CellKey.planner("B6"), model: model)
            }
        }
    }
}

@MainActor
struct PredictionSection: View {
    let model: AppModel

    var body: some View {
        Section("Voorspelling") {
            BrewAdaptiveGrid(
                minimumColumnWidth: 200,
                maximumColumnCount: 4,
                compactColumnCount: 2,
                spacing: 10
            ) {
                MetricCard("Totale storting", CellKey.planner("D25"), model: model, unit: "kg", fractionDigits: 2)
                MetricCard("Stamwort", CellKey.planner("E25"), model: model, unit: "°P")
                MetricCard("Begin-SG", CellKey.planner("K12"), model: model, multiplier: 0.001, fractionDigits: 3)
                MetricCard("Verwacht eind-SG", CellKey.planner("I26"), model: model, multiplier: 0.001, fractionDigits: 3)
                MetricCard("Kookkleur", CellKey.planner("F26"), model: model, unit: "EBC")
                MetricCard("Bitterheid", CellKey.planner("F43"), model: model, unit: "IBU")
                MetricCard("Alcohol vóór bottelen", CellKey.planner("H27"), model: model, unit: "%", multiplier: 100)
                MetricCard("Nodige wort", CellKey.planner("L27"), model: model, unit: "L")
            }
            beerColor
        }

        Section {
            BrewPredictiveVisualsView(
                profile: BrewPredictiveProfile(
                    engine: model.engine,
                    customIngredients: model.customIngredients
                )
            )
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
        } header: {
            BrewSectionHeader(
                "Voorspeld smaakprofiel",
                subtitle: "Smaakwiel, zes assen en ingrediëntrelaties",
                systemImage: "circle.hexagongrid",
                color: BrewTheme.purple
            )
        }

        Section("Water, volumes en rendement") {
            DisclosureGroup("Alle berekende waarden") {
                BrewFormGrid(minimumColumnWidth: 300) {
                    CellValue("Maischwater", key: CellKey.planner("B28"), model: model, unit: "L")
                    CellValue("Spoelwater", key: CellKey.planner("E33"), model: model, unit: "L")
                    CellValue("Wort bij 20 °C", key: CellKey.planner("L27"), model: model, unit: "L")
                    CellValue("Kookwort bij 75 °C", key: CellKey.planner("K22"), model: model, unit: "L")
                    CellValue("Kookwort bij 100 °C", key: CellKey.planner("L22"), model: model, unit: "L")
                    CellValue("Totale waterbehoefte", key: CellKey.planner("L24"), model: model, unit: "L")
                    CellValue("Verdampingswater", key: CellKey.planner("O44"), model: model, unit: "L")
                    CellValue("Hopverlies", key: CellKey.planner("O43"), model: model, unit: "L")
                    CellValue("Totaal verlieswater", key: CellKey.planner("O47"), model: model, unit: "L")
                    CellValue("Minimaal maischketelvolume", key: CellKey.planner("L29"), model: model, unit: "L")
                    CellValue("Minimaal verwarmingsvermogen", key: CellKey.planner("L33"), model: model, unit: "kW")
                    CellValue("Dichtheid vóór koken", key: CellKey.planner("K31"), model: model, multiplier: 0.001, fractionDigits: 3)
                    CellValue("Stop met spoelen bij SG", key: CellKey.planner("B34"), model: model, multiplier: 0.001, fractionDigits: 3)
                    CellValue("Stop met spoelen bij °Plato", key: CellKey.planner("C34"), model: model, unit: "°P")
                    CellValue("Brixratio", key: CellKey.planner("K24"), model: model, fractionDigits: 4)
                    CellValue("Voorspeld eind-°Plato", key: CellKey.planner("I25"), model: model, unit: "°P")
                    CellValue("Werkelijk brouwzaalrendement", key: CellKey.planner("K51"), model: model, unit: "%", multiplier: 100)
                }
            }
        }
    }

    private var beerColor: some View {
        let beerColor = BeerColor(engine: model.engine)
        return HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 10)
                .fill(beerColor.color)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary.opacity(0.3)))
                .frame(width: 54, height: 54)
            VStack(alignment: .leading) {
                Text("Voorspelde bierkleur")
                    .font(.subheadline)
                Text("\(model.engine.displayString(forKey: CellKey.planner("F26"))) EBC • \(beerColor.hex)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

@MainActor
struct FermentablesSection: View {
    let model: AppModel

    var body: some View {
        Section("Mouten en granen") {
            BrewFormGrid(minimumColumnWidth: 340) {
                ForEach(8...18, id: \.self) { row in
                    DisclosureGroup("Grondstof \(row - 7)") {
                        CellPicker("Mout of graan", key: CellKey.planner("A\(row)"), model: model, options: model.maltOptions)
                        CellNumberField("Hoeveelheid (kg)", key: CellKey.planner("D\(row)"), model: model)
                        CellValue("Opbrengst", key: CellKey.planner("B\(row)"), model: model, unit: "%")
                        CellValue("Kleur", key: CellKey.planner("C\(row)"), model: model, unit: "EBC")
                        CellValue("Extract", key: CellKey.planner("E\(row)"), model: model, unit: "°P")
                        CellValue("Aandeel in gewicht", key: CellKey.planner("G\(row)"), model: model, unit: "%")
                        CellValue("Aandeel in extract", key: CellKey.planner("H\(row)"), model: model, unit: "%")
                        CellValue("Voorspeld aandeel eind-SG", key: CellKey.planner("I\(row)"), model: model)
                    }
                }
            }
        }

        Section("Suikers en extracten in de kookketel") {
            BrewFormGrid(minimumColumnWidth: 340) {
                ForEach(19...23, id: \.self) { row in
                    DisclosureGroup("Suiker of extract \(row - 18)") {
                        CellPicker("Ingrediënt", key: CellKey.planner("A\(row)"), model: model, options: model.sugarOptions)
                        CellNumberField("Hoeveelheid (kg)", key: CellKey.planner("D\(row)"), model: model)
                        CellValue("Opbrengst", key: CellKey.planner("B\(row)"), model: model, unit: "%")
                        CellValue("Kleur", key: CellKey.planner("C\(row)"), model: model, unit: "EBC")
                        CellValue("Extract", key: CellKey.planner("E\(row)"), model: model, unit: "°P")
                        CellValue("Aandeel in gewicht", key: CellKey.planner("G\(row)"), model: model, unit: "%")
                        CellValue("Aandeel in extract", key: CellKey.planner("H\(row)"), model: model, unit: "%")
                    }
                }
            }
            BrewFormGrid(minimumColumnWidth: 300) {
                CellNumberField("Clarimalt/caramelkleur: opbrengst (%)", key: CellKey.planner("B24"), model: model)
                CellNumberField("Clarimalt/caramelkleur: EBC", key: CellKey.planner("C24"), model: model)
                CellNumberField("Clarimalt/caramelkleur: gram", key: CellKey.planner("D24"), model: model)
                CellValue("Kleurbijdrage", key: CellKey.planner("F24"), model: model, unit: "EBC")
            }
        }

        Section("Totalen") {
            BrewFormGrid(minimumColumnWidth: 280) {
                CellValue("Totale storting", key: CellKey.planner("D25"), model: model, unit: "kg")
                CellValue("Totaal extract", key: CellKey.planner("E25"), model: model, unit: "°P")
                CellValue("Totale kleur vóór koken", key: CellKey.planner("F25"), model: model, unit: "EBC")
            }
        }
    }
}

@MainActor
struct MashSection: View {
    let model: AppModel

    var body: some View {
        Section("Maischschema") {
            BrewFormGrid(minimumColumnWidth: 300) {
                CellValue("Maischwater", key: CellKey.planner("B28"), model: model, unit: "L")
                CellValue("Storttemperatuur", key: CellKey.planner("D28"), model: model, unit: "°C")
                ForEach(29...32, id: \.self) { row in
                    MashScheduleRow(row: row, model: model)
                }
            }
            CellTextBlock("Filterspoelen", key: CellKey.planner("A33"), model: model)
            BrewFormGrid(minimumColumnWidth: 300) {
                CellValue("Spoelwatertemperatuur", key: CellKey.planner("B33"), model: model)
                CellValue("Nodig spoelwater", key: CellKey.planner("E33"), model: model, unit: "L")
                CellValue("Stop spoelen bij SG", key: CellKey.planner("B34"), model: model, multiplier: 0.001, fractionDigits: 3)
            }
            Text("Corrigeer de pH na 10 minuten naar 5,4–5,8. Houd het spoelwater op maximaal 80 °C en stuur de pH bij naar 5,2–5,5.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        Section("High gravity brewing") {
            DisclosureGroup("Optionele koudwatercorrectie") {
                BrewFormGrid(minimumColumnWidth: 300) {
                    CellNumberField("Koud water (L)", key: CellKey.planner("C45"), model: model)
                    CellValue("Resterend spoelwater", key: CellKey.planner("E45"), model: model, unit: "L")
                    CellValue("Stop spoelen bij SG", key: CellKey.planner("H45"), model: model, multiplier: 0.001, fractionDigits: 3)
                    CellValue("Stop spoelen bij °Plato", key: CellKey.planner("I45"), model: model, unit: "°P")
                    CellValue("Wort vóór koken", key: CellKey.planner("J45"), model: model, unit: "L")
                    CellValue("SG vóór koken", key: CellKey.planner("K45"), model: model, multiplier: 0.001, fractionDigits: 3)
                    CellValue("°Plato vóór koken", key: CellKey.planner("L45"), model: model, unit: "°P")
                }
                Text("Maximaal 20% van de gewenste liters. Minimum 11,9 °Plato of SG 1048 voor het beslag uit granen.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

@MainActor
struct MashScheduleRow: View {
    let row: Int
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.engine.displayString(forKey: CellKey.planner("A\(row)")))
                .font(.subheadline)
            HStack(spacing: 12) {
                Text(model.engine.displayString(forKey: CellKey.planner("B\(row)")) + " °C")
                Text(model.engine.displayString(forKey: CellKey.planner("C\(row)")))
                Text(model.engine.displayString(forKey: CellKey.planner("D\(row)")) + " min")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
