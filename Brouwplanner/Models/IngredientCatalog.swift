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

    init(engine: WorkbookEngine, customIngredients: [CustomIngredient] = []) {
        var beers: [CatalogEntry] = []
        for row in 3...56 {
            let name = Self.string(engine, "A", row)
            guard Self.isIngredient(name) else { continue }
            let plato = Self.string(engine, "B", row)
            let sg = Self.string(engine, "C", row)
            let alcohol = Self.string(engine, "D", row)
            let ebc = Self.string(engine, "E", row)
            let ibu = Self.string(engine, "F", row)
            beers.append(CatalogEntry(
                id: "A\(row)",
                title: name,
                subtitle: "\(plato) °Plato • \(alcohol)% alcohol • \(ebc) EBC • \(ibu) IBU",
                details: Self.details([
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
            let name = Self.string(engine, "H", row)
            guard Self.isIngredient(name) else { continue }
            let yield = Self.string(engine, "I", row)
            let color = Self.string(engine, "J", row)
            let correction = Self.string(engine, "K", row)
            malts.append(CatalogEntry(
                id: "H\(row)",
                title: name,
                subtitle: "Opbrengst \(yield)% • \(color) EBC",
                details: Self.details([
                    ("Opbrengst", yield + " %"),
                    ("Kleur", color + " EBC"),
                    ("Vergistingscorrectie", correction),
                ])
            ))
        }

        var sugars: [CatalogEntry] = []
        for row in 3...100 {
            let name = Self.string(engine, "M", row)
            guard Self.isIngredient(name) else { continue }
            let yield = Self.string(engine, "N", row)
            let color = Self.string(engine, "O", row)
            let fermentability = Self.string(engine, "P", row)
            sugars.append(CatalogEntry(
                id: "M\(row)",
                title: name,
                subtitle: "Opbrengst \(yield)% • \(color) EBC",
                details: Self.details([
                    ("Opbrengst", yield + " %"),
                    ("Kleur", color + " EBC"),
                    ("Vergistbaarheid", fermentability),
                ])
            ))
        }

        var hops: [CatalogEntry] = []
        for row in 3...150 {
            let name = Self.string(engine, "R", row)
            guard Self.isIngredient(name) else { continue }
            let alpha = Self.string(engine, "S", row)
            let properties = Self.string(engine, "T", row)
            let substitutes = Self.string(engine, "U", row)
            let beerType = Self.string(engine, "V", row)
            hops.append(CatalogEntry(
                id: "R\(row)",
                title: name,
                subtitle: "Alfazuur \(alpha)% • \(beerType)",
                details: Self.details([
                    ("Gemiddeld alfazuur", alpha + " %"),
                    ("Eigenschappen", properties),
                    ("Vervangers", substitutes),
                    ("Biertype", beerType),
                ])
            ))
        }

        var yeasts: [CatalogEntry] = []
        for row in 3...150 {
            let name = Self.string(engine, "X", row)
            guard Self.isIngredient(name), name.range(of: #"^\d+\)"#, options: .regularExpression) == nil else { continue }
            let maltAttenuation = Self.string(engine, "Y", row)
            let sugarAttenuation = Self.string(engine, "Z", row)
            let temperature = Self.string(engine, "AA", row)
            let description = Self.string(engine, "AB", row)
            let form = Self.string(engine, "AC", row)
            yeasts.append(CatalogEntry(
                id: "X\(row)",
                title: name,
                subtitle: "Vergistingsadvies \(temperature) °C",
                details: Self.details([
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
            let name = Self.string(engine, "AE", row)
            guard Self.isIngredient(name) else { continue }
            let unit = Self.string(engine, "AF", row)
            let advice = Self.string(engine, "AG", row)
            additives.append(CatalogEntry(
                id: "AE\(row)",
                title: name,
                subtitle: unit + " • " + advice,
                details: Self.details([
                    ("Eenheid", unit),
                    ("Advies", advice),
                ])
            ))
        }

        var catalogGroups = [
            CatalogGroup(title: "Bieren", entries: beers),
            CatalogGroup(title: "Mouten en granen", entries: malts),
            CatalogGroup(title: "Suikers en extracten", entries: sugars),
            CatalogGroup(title: "Hop", entries: hops),
            CatalogGroup(title: "Gisten", entries: yeasts),
            CatalogGroup(title: "Kruiden en additieven", entries: additives),
        ]
        if !customIngredients.isEmpty {
            let entries = customIngredients
                .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                .map(\.catalogEntry)
            catalogGroups.append(CatalogGroup(title: "Mijn ingrediënten", entries: entries))
        }
        groups = catalogGroups
    }

    private static func string(_ engine: WorkbookEngine, _ column: String, _ row: Int) -> String {
        engine.displayString(forKey: CellKey.info("\(column)\(row)"))
    }

    private static func isIngredient(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && !trimmed.contains("Kies ") && !trimmed.hasPrefix("Naam ")
    }

    private static func details(_ values: [(String, String)]) -> [CatalogDetail] {
        values.compactMap { pair in
            let trimmed = pair.1.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed != " %", trimmed != " EBC", trimmed != " °C" else {
                return nil
            }
            return CatalogDetail(label: pair.0, value: pair.1)
        }
    }
}
