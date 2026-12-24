import Foundation

enum CustomIngredientCategory: String, Codable, CaseIterable, Identifiable, Hashable {
    case malt
    case sugar
    case hop
    case yeast
    case additive
    case beer

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .malt:
            return "Mout of graan"
        case .sugar:
            return "Suiker of extract"
        case .hop:
            return "Hop"
        case .yeast:
            return "Gist"
        case .additive:
            return "Additief"
        case .beer:
            return "Bier"
        }
    }

    var propertyKeys: [CustomIngredientPropertyKey] {
        switch self {
        case .malt:
            return [.yield, .color, .correction, .notes]
        case .sugar:
            return [.yield, .color, .fermentability, .notes]
        case .hop:
            return [.alpha, .form, .properties, .substitutes, .beerType, .notes]
        case .yeast:
            return [.maltAttenuation, .sugarAttenuation, .temperature, .form, .notes]
        case .additive:
            return [.unit, .advice, .notes]
        case .beer:
            return [.plato, .specificGravity, .alcohol, .ebc, .ibu, .notes]
        }
    }

    var requiredPropertyKeys: [CustomIngredientPropertyKey] {
        switch self {
        case .malt:
            return [.yield, .color, .correction]
        case .sugar:
            return [.yield, .color, .fermentability]
        case .hop:
            return [.alpha, .form]
        case .yeast:
            return [.maltAttenuation, .sugarAttenuation, .temperature, .form]
        case .additive:
            return [.unit]
        case .beer:
            return []
        }
    }
}

enum CustomIngredientPropertyKey: String, Codable, CaseIterable, Identifiable, Hashable {
    case yield
    case color
    case correction
    case fermentability
    case alpha
    case form
    case properties
    case substitutes
    case beerType
    case maltAttenuation
    case sugarAttenuation
    case temperature
    case unit
    case advice
    case plato
    case specificGravity
    case alcohol
    case ebc
    case ibu
    case notes

    var id: String {
        rawValue
    }

    var label: String {
        switch self {
        case .yield:
            return "Opbrengst (%)"
        case .color, .ebc:
            return "Kleur (EBC)"
        case .correction:
            return "Vergistingscorrectie (%)"
        case .fermentability:
            return "Vergistbaarheid (%)"
        case .alpha:
            return "Alfazuur (%)"
        case .form:
            return "Vorm"
        case .properties:
            return "Eigenschappen"
        case .substitutes:
            return "Vervangers"
        case .beerType:
            return "Biertype"
        case .maltAttenuation:
            return "SVG op mout (%)"
        case .sugarAttenuation:
            return "SVG op suiker (%)"
        case .temperature:
            return "Adviestemperatuur (°C)"
        case .unit:
            return "Eenheid"
        case .advice:
            return "Advies"
        case .plato:
            return "Stamwort (°Plato)"
        case .specificGravity:
            return "Stamwort (SG)"
        case .alcohol:
            return "Alcohol (%)"
        case .ibu:
            return "Bitterheid (IBU)"
        case .notes:
            return "Notities"
        }
    }

    var placeholder: String {
        if isNumeric {
            return "Bijv. 12,5"
        }
        switch self {
        case .temperature:
            return "Bijv. 18...22"
        case .unit:
            return "Bijv. g/L"
        case .properties:
            return "Smaak en aroma"
        case .advice:
            return "Wanneer en hoeveel toevoegen"
        case .notes:
            return "Herkomst, gebruik of andere details"
        default:
            return ""
        }
    }

    var isNumeric: Bool {
        switch self {
        case .yield, .color, .correction, .fermentability, .alpha, .maltAttenuation, .sugarAttenuation, .plato, .specificGravity, .alcohol, .ebc, .ibu:
            return true
        default:
            return false
        }
    }

    var isMultiline: Bool {
        switch self {
        case .properties, .substitutes, .advice, .notes:
            return true
        default:
            return false
        }
    }

    func options(for category: CustomIngredientCategory) -> [PickerOption] {
        guard self == .form else {
            return []
        }
        switch category {
        case .hop:
            return [
                PickerOption(value: "", title: "— Kies —"),
                PickerOption(value: "PELL", title: "Pellets (PELL)"),
                PickerOption(value: "BLM", title: "Bloemen (BLM)"),
            ]
        case .yeast:
            return [
                PickerOption(value: "", title: "— Kies —"),
                PickerOption(value: "k", title: "Korrel (k)"),
                PickerOption(value: "v", title: "Vloeibaar (v)"),
            ]
        default:
            return []
        }
    }
}

struct CustomIngredient: Identifiable, Codable, Equatable {
    let id: UUID
    var createdAt: Date
    var updatedAt: Date
    var name: String
    var category: CustomIngredientCategory
    var values: [String: String]

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        name: String,
        category: CustomIngredientCategory,
        values: [CustomIngredientPropertyKey: String] = [:]
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.name = name
        self.category = category
        var storedValues: [String: String] = [:]
        for key in category.propertyKeys {
            storedValues[key.rawValue] = values[key] ?? ""
        }
        self.values = storedValues
    }

    var catalogID: String {
        "custom-\(id.uuidString)"
    }

    var propertyValues: [CustomIngredientPropertyKey: String] {
        Dictionary(uniqueKeysWithValues: category.propertyKeys.map { ($0, self[$0]) })
    }

    subscript(key: CustomIngredientPropertyKey) -> String {
        get {
            values[key.rawValue] ?? ""
        }
        set {
            values[key.rawValue] = newValue
        }
    }

    func number(for key: CustomIngredientPropertyKey) -> Double? {
        let normalized = self[key]
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "%", with: "")
            .replacingOccurrences(of: " ", with: "")
        guard let value = Double(normalized), value.isFinite else {
            return nil
        }
        return value
    }

    var validationError: String? {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "Geef het ingrediënt een naam."
        }
        for key in category.requiredPropertyKeys where self[key].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "\(key.label) is verplicht."
        }
        for key in category.propertyKeys where key.isNumeric {
            let value = self[key].trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty, number(for: key) == nil {
                return "\(key.label) moet een geldig getal zijn."
            }
        }
        return nil
    }

    mutating func normalize() {
        name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let allowedKeys = Set(category.propertyKeys.map(\.rawValue))
        values = values
            .filter { allowedKeys.contains($0.key) }
            .mapValues { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        for key in category.propertyKeys where values[key.rawValue] == nil {
            values[key.rawValue] = ""
        }
    }

    var catalogEntry: CatalogEntry {
        let details = category.propertyKeys.compactMap { key -> CatalogDetail? in
            let value = self[key].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty else {
                return nil
            }
            return CatalogDetail(label: key.label, value: displayValue(for: key))
        }
        return CatalogEntry(
            id: catalogID,
            title: name,
            subtitle: catalogSubtitle,
            details: details
        )
    }

    private func displayValue(for key: CustomIngredientPropertyKey) -> String {
        let value = self[key]
        if key == .form, let option = key.options(for: category).first(where: { $0.value == value }) {
            return option.title
        }
        return value
    }

    private var catalogSubtitle: String {
        switch category {
        case .malt, .sugar:
            return "Opbrengst \(self[.yield])% • \(self[.color]) EBC"
        case .hop:
            return "Alfazuur \(self[.alpha])% • \(displayValue(for: .form))"
        case .yeast:
            return "Vergistingsadvies \(self[.temperature]) °C • \(displayValue(for: .form))"
        case .additive:
            let advice = self[.advice].trimmingCharacters(in: .whitespacesAndNewlines)
            return advice.isEmpty ? self[.unit] : "\(self[.unit]) • \(advice)"
        case .beer:
            return [
                self[.plato].isEmpty ? nil : "\(self[.plato]) °Plato",
                self[.alcohol].isEmpty ? nil : "\(self[.alcohol])% alcohol",
                self[.ebc].isEmpty ? nil : "\(self[.ebc]) EBC",
                self[.ibu].isEmpty ? nil : "\(self[.ibu]) IBU",
            ].compactMap { $0 }.joined(separator: " • ")
        }
    }
}
