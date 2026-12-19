import Foundation

@MainActor
struct BrewSheetText {
    let model: AppModel

    func make() -> String {
        var lines: [String] = []
        lines.append(value(CellKey.brewTable("B2")))
        lines.append(String(repeating: "=", count: 42))
        lines.append("Bier: \(value(CellKey.planner("A1")))")
        lines.append("Type: \(value(CellKey.planner("A2")))")
        lines.append("Brouwdatum: \(date(CellKey.planner("K1")))")
        lines.append("Botteldatum: \(date(CellKey.planner("K2")))")
        lines.append("")
        lines.append("BROUWGEGEVENS")
        lines.append("Gewenste liters: \(value(CellKey.planner("B3"))) L")
        lines.append("Begin-SG: \(scaledValue(CellKey.planner("K12"), multiplier: 0.001, fractionDigits: 3))")
        lines.append("Begin-°Plato: \(value(CellKey.planner("E25")))")
        lines.append("Begin-Brix: \(value(CellKey.planner("L12")))")
        lines.append("Gist: \(value(CellKey.planner("D3")))")
        lines.append("Datum giststarter: \(value(CellKey.brewTable("E11")))")
        lines.append("Rendement: \(scaledValue(CellKey.planner("G2"), multiplier: 100, fractionDigits: 1)) %")
        lines.append("Kooktijd: \(value(CellKey.planner("K4"))) min")
        lines.append("Maischketelvolume: \(value(CellKey.planner("L29"))) L")
        lines.append("Maischwater: \(value(CellKey.planner("B28"))) L")
        lines.append("Spoelwater: \(value(CellKey.planner("E33"))) L")
        lines.append("Verwachte alcohol: \(scaledValue(CellKey.planner("H27"), multiplier: 100, fractionDigits: 1)) %")
        lines.append("Kg mout: \(value(CellKey.planner("D25")))")
        lines.append("Beslagdikte: \(value(CellKey.planner("G1"))) L/kg")
        lines.append("EBC: \(value(CellKey.planner("F26")))")
        lines.append("IBU: \(value(CellKey.planner("F43")))")
        lines.append("High gravity koud water: \(value(CellKey.planner("C45"))) L")
        lines.append("Stop spoelen bij SG: \(scaledValue(CellKey.planner("B34"), multiplier: 0.001, fractionDigits: 3))")
        lines.append("")
        lines.append("MOUTEN EN GRANEN")
        for row in 8...18 {
            appendIngredient(&lines, name: CellKey.planner("A\(row)"), amount: CellKey.planner("D\(row)"), unit: "kg", extra: CellKey.planner("H\(row)"), extraUnit: "% extract")
        }
        lines.append("")
        lines.append("SUIKERS EN EXTRACTEN")
        for row in 19...23 {
            appendIngredient(&lines, name: CellKey.planner("A\(row)"), amount: CellKey.planner("D\(row)"), unit: "kg", extra: CellKey.planner("H\(row)"), extraUnit: "% extract")
        }
        lines.append("")
        lines.append("MAISCHSCHEMA")
        lines.append("Storten: \(value(CellKey.planner("D28"))) °C")
        for row in 29...32 {
            let name = value(CellKey.planner("A\(row)"))
            guard !name.isEmpty else { continue }
            lines.append("\(name): \(value(CellKey.planner("B\(row)"))) °C, \(value(CellKey.planner("D\(row)"))) min")
        }
        lines.append("Filterspoelen: \(value(CellKey.planner("B33"))), \(value(CellKey.planner("E33"))) L")
        lines.append("")
        lines.append("HOP")
        for row in 36...41 {
            appendIngredient(&lines, name: CellKey.planner("A\(row)"), amount: CellKey.planner("C\(row)"), unit: "g", extra: CellKey.planner("E\(row)"), extraUnit: "min")
        }
        lines.append("Geïsomeriseerd extract: \(value(CellKey.planner("C42"))) g")
        lines.append("Totale IBU: \(value(CellKey.planner("F43")))")
        lines.append("")
        lines.append("KRUIDEN EN ADDITIEVEN")
        for row in 35...43 {
            appendIngredient(&lines, name: CellKey.planner("G\(row)"), amount: CellKey.planner("J\(row)"), unit: value(CellKey.planner("K\(row)")), extra: CellKey.planner("L\(row)"), extraUnit: "min")
        }
        lines.append("")
        lines.append("GISTING")
        lines.append("Gistvoeding: \(value(CellKey.brewTable("K38"))) g")
        lines.append("Temperatuur 1: \(value(CellKey.brewTable("K39"))) °C")
        lines.append("Temperatuur 2: \(value(CellKey.brewTable("K40"))) °C")
        lines.append("Gist toegevoegd: \(date(CellKey.brewTable("K41")))")
        lines.append("Einde hoofdgisting: \(date(CellKey.brewTable("K42")))")
        lines.append("Einde nagisting: \(date(CellKey.brewTable("K43")))")
        lines.append("Lageringstemperatuur: \(value(CellKey.brewTable("K44"))) °C")
        lines.append("Eind-SG: \(value(CellKey.brewTable("K45")))")
        lines.append("Alcohol na gisting: \(scaledValue(CellKey.planner("G52"), multiplier: 100, fractionDigits: 1)) %")
        lines.append("Alcohol op fles: \(scaledValue(CellKey.planner("B56"), multiplier: 100, fractionDigits: 1)) %")
        lines.append("")
        lines.append("BOTTELEN EN VOORRAAD")
        lines.append("Te bottelen: \(value(CellKey.brewTable("K50"))) L")
        lines.append("Bottelsuiker: \(value(CellKey.brewTable("J51"))) g/L = \(value(CellKey.brewTable("K51"))) g")
        lines.append("Bottelgist: \(value(CellKey.brewTable("K52")))")
        lines.append("Botteldatum: \(date(CellKey.brewTable("J53")))")
        for row in 49...53 {
            let count = value(CellKey.brewTable("B\(row)"))
            guard count != "0", !count.isEmpty else { continue }
            lines.append("\(count) × \(value(CellKey.brewTable("E\(row)"))) L = \(value(CellKey.brewTable("F\(row)"))) L")
        }
        lines.append("Overschot: \(value(CellKey.brewTable("F54"))) L")
        let notes = value(CellKey.planner("A59"))
        if !notes.isEmpty {
            lines.append("")
            lines.append("NOTITIES")
            lines.append(notes)
        }
        return lines.joined(separator: "\n")
    }

    private func appendIngredient(_ lines: inout [String], name: String, amount: String, unit: String, extra: String? = nil, extraUnit: String = "") {
        let ingredient = value(name)
        let trimmed = ingredient.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("Kies ") else {
            return
        }
        var line = "\(ingredient): \(value(amount)) \(unit)"
        if let extra {
            let extraValue = value(extra)
            if !extraValue.isEmpty {
                line += " • \(extraValue) \(extraUnit)"
            }
        }
        lines.append(line)
    }

    private func value(_ key: String) -> String {
        model.engine.displayString(forKey: key)
    }

    private func scaledValue(_ key: String, multiplier: Double, fractionDigits: Int) -> String {
        let value = model.engine.value(forKey: key)
        if case .number(let number) = value {
            return String(format: "%.\(fractionDigits)f", number * multiplier)
        }
        return value.displayText
    }

    private func date(_ key: String) -> String {
        guard let date = model.date(forKey: key) else {
            return value(key)
        }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}
