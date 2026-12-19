import Foundation

struct CatalogDetail: Identifiable, Equatable {
    let label: String
    let value: String

    var id: String {
        label
    }
}

struct CatalogEntry: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let details: [CatalogDetail]
}

struct CatalogGroup: Identifiable, Equatable {
    let title: String
    let entries: [CatalogEntry]

    var id: String {
        title
    }
}

struct IngredientCatalog {
    let groups: [CatalogGroup]

    init(engine: WorkbookEngine) {
        var beers: [CatalogEntry] = []
        for row in 3...56 {
            let name = string(engine, "A", row)
            guard isIngredient(name) else { continue }
            let plato = string(engine, "B", row)
            let sg = string(engine, "C", row)
            let alcohol = string(engine, "D", row)
            let ebc = string(engine, "E", row)
            let ibu = string(engine, "F", row)
            beers.append(CatalogEntry(
                id: "A\(row)",
                title: name,
                subtitle: "\(plato) °Plato • \(alcohol)% alcohol • \(ebc) EBC • \(ibu) IBU",
                details: details([
                    ("Stamwort (°Plato)", plato),
                    ("Stamwort (SG)", sg),
                    ("Alcohol", alcohol + " %"),
                    ("Kleur", ebc + " EBC"),
                    ("Bitterheid", ibu + " IBU"),
                ])
            ))
        }

        var malts: [CatalogEntry] = []
        for row in 3...79 {
            let name = string(engine, "H", row)
            guard isIngredient(name) else { continue }
            let yield = string(engine, "I", row)
            let color = string(engine, "J", row)
            let correction = string(engine, "K", row)
            malts.append(CatalogEntry(
                id: "H\(row)",
                title: name,
                subtitle: "Opbrengst \(yield)% • \(color) EBC",
                details: details([
                    ("Opbrengst", yield + " %"),
                    ("Kleur", color + " EBC"),
                    ("Vergistingscorrectie", correction),
                ])
            ))
        }

        var sugars: [CatalogEntry] = []
        for row in 3...100 {
            let name = string(engine, "M", row)
            guard isIngredient(name) else { continue }
            let yield = string(engine, "N", row)
            let color = string(engine, "O", row)
            let fermentability = string(engine, "P", row)
            sugars.append(CatalogEntry(
                id: "M\(row)",
                title: name,
                subtitle: "Opbrengst \(yield)% • \(color) EBC",
                details: details([
                    ("Opbrengst", yield + " %"),
                    ("Kleur", color + " EBC"),
                    ("Vergistbaarheid", fermentability),
                ])
            ))
        }

        var hops: [CatalogEntry] = []
        for row in 3...150 {
            let name = string(engine, "R", row)
            guard isIngredient(name) else { continue }
            let alpha = string(engine, "S", row)
            let properties = string(engine, "T", row)
            let substitutes = string(engine, "U", row)
            let beerType = string(engine, "V", row)
            hops.append(CatalogEntry(
                id: "R\(row)",
                title: name,
                subtitle: "Alfazuur \(alpha)% • \(beerType)",
                details: details([
                    ("Gemiddeld alfazuur", alpha + " %"),
                    ("Eigenschappen", properties),
                    ("Vervangers", substitutes),
                    ("Biertype", beerType),
                ])
            ))
        }

        var yeasts: [CatalogEntry] = []
        for row in 3...150 {
            let name = string(engine, "X", row)
            guard isIngredient(name), name.range(of: #"^\d+\)"#, options: .regularExpression) == nil else { continue }
            let maltAttenuation = string(engine, "Y", row)
            let sugarAttenuation = string(engine, "Z", row)
            let temperature = string(engine, "AA", row)
            let description = string(engine, "AB", row)
            let form = string(engine, "AC", row)
            yeasts.append(CatalogEntry(
                id: "X\(row)",
                title: name,
                subtitle: "Vergistingsadvies \(temperature) °C",
                details: details([
                    ("SVG op mout", maltAttenuation),
                    ("SVG op suiker", sugarAttenuation),
                    ("Adviestemperatuur", temperature + " °C"),
                    ("Eigenschappen", description),
                    ("Vorm", form),
                ])
            ))
        }

        var additives: [CatalogEntry] = []
        for row in 3...100 {
            let name = string(engine, "AE", row)
            guard isIngredient(name) else { continue }
            let unit = string(engine, "AF", row)
            let advice = string(engine, "AG", row)
            additives.append(CatalogEntry(
                id: "AE\(row)",
                title: name,
                subtitle: unit + " • " + advice,
                details: details([
                    ("Eenheid", unit),
                    ("Advies", advice),
                ])
            ))
        }

        groups = [
            CatalogGroup(title: "Bieren", entries: beers),
            CatalogGroup(title: "Mouten en granen", entries: malts),
            CatalogGroup(title: "Suikers en extracten", entries: sugars),
            CatalogGroup(title: "Hop", entries: hops),
            CatalogGroup(title: "Gisten", entries: yeasts),
            CatalogGroup(title: "Kruiden en additieven", entries: additives),
        ]
    }

    private func string(_ engine: WorkbookEngine, _ column: String, _ row: Int) -> String {
        engine.displayString(forKey: CellKey.info("\(column)\(row)"))
    }

    private func isIngredient(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && !trimmed.contains("Kies ") && !trimmed.hasPrefix("Naam ")
    }

    private func details(_ values: [(String, String)]) -> [CatalogDetail] {
        values.compactMap { pair in
            let trimmed = pair.1.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed != " %", trimmed != " EBC", trimmed != " °C" else {
                return nil
            }
            return CatalogDetail(label: pair.0, value: pair.1)
        }
    }
}
