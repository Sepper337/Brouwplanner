import Foundation

enum BrewProfileFamily: String, CaseIterable, Identifiable, Hashable {
    case water
    case malt
    case hop
    case yeast
    case additive

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .water:
            return "Water"
        case .malt:
            return "Mout"
        case .hop:
            return "Hop"
        case .yeast:
            return "Gist"
        case .additive:
            return "Additief"
        }
    }
}

enum BrewFlavorNote: String, CaseIterable, Identifiable, Hashable {
    case caramel
    case toast
    case chocolate
    case coffee
    case nuts
    case sugarwork
    case citrus
    case tropical
    case earthy
    case floral
    case spicy
    case pine
    case banana
    case apple
    case pepper
    case soap
    case bananaSyrup
    case sulfur

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .caramel:
            return "Karamel"
        case .toast:
            return "Toast"
        case .chocolate:
            return "Chocolade"
        case .coffee:
            return "Koffie"
        case .nuts:
            return "Noten"
        case .sugarwork:
            return "Suikerwerk"
        case .citrus:
            return "Citrus"
        case .tropical:
            return "Tropisch"
        case .earthy:
            return "Aards"
        case .floral:
            return "Bloemig"
        case .spicy:
            return "Kruidig"
        case .pine:
            return "Pine (den)"
        case .banana:
            return "Banaan"
        case .apple:
            return "Appel"
        case .pepper:
            return "Peper"
        case .soap:
            return "Zeep"
        case .bananaSyrup:
            return "Bananensiroop"
        case .sulfur:
            return "Zwavel"
        }
    }

    var family: BrewProfileFamily {
        switch self {
        case .caramel, .toast, .chocolate, .coffee, .nuts, .sugarwork:
            return .malt
        case .citrus, .tropical, .earthy, .floral, .spicy, .pine:
            return .hop
        case .banana, .apple, .pepper, .soap, .bananaSyrup, .sulfur:
            return .yeast
        }
    }

    var ring: Int {
        switch self {
        case .caramel, .toast, .chocolate, .citrus, .tropical, .earthy, .banana, .apple, .pepper:
            return 2
        case .coffee, .nuts, .sugarwork, .floral, .spicy, .pine, .soap, .bananaSyrup, .sulfur:
            return 3
        }
    }

    static func notes(for family: BrewProfileFamily, ring: Int? = nil) -> [BrewFlavorNote] {
        allCases.filter { $0.family == family && (ring == nil || $0.ring == ring) }
    }
}

struct BrewFlavorSource: Identifiable, Equatable {
    let id: String
    let name: String
    let family: BrewProfileFamily
    let detail: String
}

struct BrewFlavorPrediction: Identifiable, Equatable {
    let note: BrewFlavorNote
    let intensity: Double
    let sources: [BrewFlavorSource]

    var id: String {
        note.rawValue
    }
}

struct BrewProfileAxis: Identifiable, Equatable {
    let id: String
    let title: String
    let shortTitle: String
    let value: Double?
    let displayValue: String
    let scaleHint: String
}

struct BrewProfileLink: Identifiable, Equatable {
    let id: String
    let sourceID: String
    let sourceName: String
    let sourceFamily: BrewProfileFamily
    let targetID: String
    let targetTitle: String
    let targetFamily: BrewProfileFamily
    let weight: Double
    let detail: String
}

struct BrewPredictiveProfile: Equatable {
    let waterSubtitle: String
    let yeastSubtitle: String
    let activeFamilies: Set<BrewProfileFamily>
    let predictions: [BrewFlavorPrediction]
    let axes: [BrewProfileAxis]
    let links: [BrewProfileLink]

    var hasCompleteRadar: Bool {
        axes.allSatisfy { $0.value != nil }
    }

    func prediction(for note: BrewFlavorNote) -> BrewFlavorPrediction? {
        predictions.first { $0.note == note }
    }

    func axis(id: String) -> BrewProfileAxis? {
        axes.first { $0.id == id }
    }

    init(engine: WorkbookEngine, customIngredients: [CustomIngredient] = []) {
        let fermentables = Self.fermentableIngredients(engine: engine, customIngredients: customIngredients)
        let hops = Self.hopIngredients(engine: engine, customIngredients: customIngredients)
        let yeast = Self.yeastIngredient(engine: engine, customIngredients: customIngredients)
        let additives = Self.additiveIngredients(engine: engine)
        let ingredients = fermentables + hops + (yeast.map { [$0] } ?? []) + additives

        var collected: [BrewFlavorNote: [(source: BrewFlavorSource, score: Double)]] = [:]
        for ingredient in ingredients where ingredient.family != .additive {
            let source = BrewFlavorSource(
                id: ingredient.id,
                name: ingredient.name,
                family: ingredient.family,
                detail: ingredient.detail
            )
            for (note, score) in ingredient.noteWeights {
                collected[note, default: []].append((source, score))
            }
        }
        predictions = collected.map { note, entries in
            let ordered = entries.sorted { $0.score > $1.score }
            return BrewFlavorPrediction(
                note: note,
                intensity: Self.clamped(ordered.reduce(0.0) { $0 + $1.score }),
                sources: ordered.map { $0.source }
            )
        }.sorted { lhs, rhs in
            let order = BrewFlavorNote.allCases
            return (order.firstIndex(of: lhs.note) ?? 0) < (order.firstIndex(of: rhs.note) ?? 0)
        }

        links = ingredients.flatMap { ingredient in
            let noteLinks = ingredient.noteWeights
                .sorted { $0.value > $1.value }
                .prefix(2)
                .map { note, weight in
                    BrewProfileLink(
                        id: "\(ingredient.id)-\(note.rawValue)",
                        sourceID: ingredient.id,
                        sourceName: ingredient.name,
                        sourceFamily: ingredient.family,
                        targetID: note.rawValue,
                        targetTitle: note.title,
                        targetFamily: note.family,
                        weight: Self.clamped(weight, minimum: 0.001),
                        detail: ingredient.detail
                    )
                }
            guard ingredient.addsMineralWater else {
                return noteLinks
            }
            let waterLink = BrewProfileLink(
                id: "\(ingredient.id)-water-mineraal",
                sourceID: ingredient.id,
                sourceName: ingredient.name,
                sourceFamily: ingredient.family,
                targetID: "water-mineraal",
                targetTitle: "Water · mineraal",
                targetFamily: .water,
                weight: 0.5,
                detail: ingredient.detail
            )
            return noteLinks + [waterLink]
        }.sorted { lhs, rhs in
            if lhs.weight == rhs.weight {
                return lhs.sourceName.localizedCaseInsensitiveCompare(rhs.sourceName) == .orderedAscending
            }
            return lhs.weight > rhs.weight
        }

        activeFamilies = Set(ingredients.map(\.family))
        waterSubtitle = additives.contains { $0.addsMineralWater } ? "mineraal" : "zuiver"
        yeastSubtitle = Self.yeastSubtitle(
            name: Self.text(engine, CellKey.planner("D3")),
            description: Self.yeastDescription(engine: engine, customIngredients: customIngredients)
        )

        let hopContributions = hops.compactMap(\.radarContribution)
        let hopAroma = hopContributions.isEmpty ? nil : hopContributions.reduce(0, +)
        let alcoholFraction = Self.number(engine, CellKey.planner("B56"))
            ?? Self.number(engine, CellKey.planner("H27"))
        let alcohol = alcoholFraction.map { $0 * 100 }
        let carbonation = Self.number(engine, CellKey.planner("B55"))
            ?? Self.number(engine, CellKey.brewTable("J51"))
        let color = Self.nonNegative(Self.number(engine, CellKey.planner("F26")))
        axes = [
            Self.axis(
                id: "bitterness",
                title: "Bitterheid",
                shortTitle: "Bitter",
                rawValue: Self.nonNegative(Self.number(engine, CellKey.planner("F43"))),
                fullScale: 100,
                scaleHint: "0–100 IBU",
                display: { "\(Self.format($0, digits: 1)) IBU" }
            ),
            Self.axis(
                id: "sweetness",
                title: "Zoetheid / body",
                shortTitle: "Body",
                rawValue: Self.nonNegative(Self.number(engine, CellKey.planner("I25"))),
                fullScale: 10,
                scaleHint: "0–10 °P restextract · indicatie",
                display: { "\(Self.format($0, digits: 1)) °P restextract" }
            ),
            Self.axis(
                id: "hopAroma",
                title: "Hoparoma",
                shortTitle: "Hoparoma",
                rawValue: Self.nonNegative(hopAroma),
                fullScale: 5,
                scaleHint: "0–5 gewogen g/L · late giften wegen zwaarder",
                display: { "\(Self.format($0, digits: 2)) gewogen g/L" }
            ),
            Self.axis(
                id: "alcohol",
                title: "Alcohol / warmte",
                shortTitle: "Alcohol",
                rawValue: Self.nonNegative(alcohol),
                fullScale: 12,
                scaleHint: "0–12% vol",
                display: { "\(Self.format($0, digits: 1))% vol" }
            ),
            Self.axis(
                id: "carbonation",
                title: "Koolzuurindicatie",
                shortTitle: "Koolzuur",
                rawValue: Self.nonNegative(carbonation),
                fullScale: 10,
                scaleHint: "0–10 g/L bottelsuiker · geen CO₂-meting",
                display: { "\(Self.format($0, digits: 1)) g/L bottelsuiker" }
            ),
            Self.axis(
                id: "color",
                title: "Kleur",
                shortTitle: "Kleur",
                rawValue: color.map { $0 * 0.508 },
                fullScale: 40,
                scaleHint: "0–40 SRM · omgerekend uit EBC",
                display: { _ in
                    guard let color else { return "—" }
                    return "\(Self.format(color, digits: 1)) EBC · \(Self.format(color * 0.508, digits: 1)) SRM"
                }
            ),
        ]
    }

    private struct Ingredient {
        let id: String
        let name: String
        let family: BrewProfileFamily
        let detail: String
        let noteWeights: [BrewFlavorNote: Double]
        let radarContribution: Double?
        let addsMineralWater: Bool
    }

    private static func fermentableIngredients(
        engine: WorkbookEngine,
        customIngredients: [CustomIngredient]
    ) -> [Ingredient] {
        let rows = Array(8...23)
        let amounts = Dictionary(uniqueKeysWithValues: rows.map { row in
            (row, nonNegative(number(engine, CellKey.planner("D\(row)"))) ?? 0)
        })
        let total = amounts.values.reduce(0, +)
        return rows.compactMap { row in
            let name = text(engine, CellKey.planner("A\(row)"))
            let amount = amounts[row] ?? 0
            guard isIngredient(name), amount > 0 else {
                return nil
            }
            let custom = customIngredients.first {
                $0.category == (row <= 18 ? .malt : .sugar) &&
                $0.name.caseInsensitiveCompare(name) == .orderedSame
            }
            let color = nonNegative(number(engine, CellKey.planner("C\(row)")))
            let share = normalizedShare(number(engine, CellKey.planner("H\(row)")))
                ?? normalizedShare(number(engine, CellKey.planner("G\(row)")))
                ?? (total > 0 ? clamped(amount / total) : 0)
            let description = [name, custom?[.notes] ?? ""].joined(separator: " ")
            let rules: [(BrewFlavorNote, [String], Double?, Double?)] = [
                (.caramel, ["karamel*", "caramel*", "cara*", "kristal*", "crystal*"], 20, 120),
                (.toast, ["toast*", "biscuit*", "vienna*", "viennamout*", "munich*", "aromamout*"], 45, 150),
                (.chocolate, ["chocolade*", "chocolate*", "cacao*"], 300, 900),
                (.coffee, ["koffie*", "coffee*", "black*", "roost*", "geroosterd*"], 700, 1_400),
                (.nuts, ["noot*", "noten*", "nut*", "hazel*", "amandel*", "almond*"], nil, nil),
                (.sugarwork, ["suiker*", "sugar*", "stroop*", "siroop*", "syrup*", "honing*", "honey*", "kandij*", "dextrose*", "glucose*"], nil, nil),
            ]
            var weights: [BrewFlavorNote: Double] = [:]
            for (note, terms, threshold, fullScale) in rules {
                let named = containsTerm(description, terms) ? 0.85 : 0
                var colorEvidence = 0.0
                if let color, let threshold, let fullScale, color >= threshold {
                    colorEvidence = 0.25 + 0.75 * clamped((color - threshold) / max(fullScale - threshold, 1))
                }
                let evidence = max(named, colorEvidence)
                guard evidence > 0 else {
                    continue
                }
                weights[note] = clamped(evidence * (0.35 + 0.65 * share), minimum: 0.01)
            }
            let colorText = color.map { "\(format($0, digits: 1)) EBC" } ?? "kleur —"
            let detail = "\(format(amount, digits: 2)) kg · \(colorText) · \(Int(round(share * 100)))% extract"
            return Ingredient(
                id: "fermentable-\(row)",
                name: name,
                family: .malt,
                detail: detail,
                noteWeights: weights,
                radarContribution: nil,
                addsMineralWater: false
            )
        }
    }

    private static func hopIngredients(
        engine: WorkbookEngine,
        customIngredients: [CustomIngredient]
    ) -> [Ingredient] {
        let volume = nonNegative(number(engine, CellKey.planner("B3")))
        let propertyCells = [36: "AA11", 37: "AA15", 38: "AA19", 39: "AA23", 40: "AA27", 41: "AA31"]
        return (36...41).compactMap { row in
            let name = text(engine, CellKey.planner("A\(row)"))
            let grams = nonNegative(number(engine, CellKey.planner("C\(row)")))
            guard isIngredient(name), let grams, grams > 0 else {
                return nil
            }
            let custom = customIngredients.first {
                $0.category == .hop && $0.name.caseInsensitiveCompare(name) == .orderedSame
            }
            let standard = standardDescription(engine, name: name, nameColumn: "R", descriptionColumn: "T")
            let copied = propertyCells[row].map { text(engine, CellKey.planner($0)) } ?? ""
            let customText = [custom?[.properties] ?? "", custom?[.notes] ?? ""].joined(separator: " ")
            let description = [customText, standard, copied].first { usableDescription($0) } ?? ""
            let timing = text(engine, CellKey.planner("E\(row)"))
            let factor = hopTimingFactor(timing)
            let contribution: Double?
            if let factor, let volume, volume > 0 {
                contribution = grams * factor / volume
            } else {
                contribution = nil
            }
            let rules: [(BrewFlavorNote, [String])] = [
                (.citrus, ["citrus", "grapefruit*", "limoen*", "lemon*", "sinaas*", "orange*", "bergamot*"]),
                (.tropical, ["tropisch*", "tropical", "passievrucht*", "passionfruit*", "mango*", "ananas*", "papaya*", "lychee*", "litchee*", "meloen*", "melon*", "perzik*", "abrikoos*", "peach*", "apricot*"]),
                (.earthy, ["aards*", "earthy", "gronderig*", "grasachtig*", "grass*"]),
                (.floral, ["bloem*", "floral", "flowers*"]),
                (.spicy, ["kruidig*", "kruid*", "pikant*", "pittig*", "spicy", "peper*", "pepper*"]),
                (.pine, ["pine", "den", "dennen*", "hars*", "resin*"]),
            ]
            var weights: [BrewFlavorNote: Double] = [:]
            if let contribution {
                let intensity = clamped(contribution / 5)
                for (note, terms) in rules where containsTerm("\(name) \(description)", terms) {
                    weights[note] = max(intensity, 0.01)
                }
            }
            let timingText = timing.isEmpty ? "moment —" : timing
            let contributionText = contribution.map { "\(format($0, digits: 2)) gewogen g/L" } ?? "aroma —"
            return Ingredient(
                id: "hop-\(row)",
                name: name,
                family: .hop,
                detail: "\(format(grams, digits: 1)) g · \(timingText) · \(contributionText)",
                noteWeights: weights,
                radarContribution: contribution,
                addsMineralWater: false
            )
        }
    }

    private static func yeastIngredient(
        engine: WorkbookEngine,
        customIngredients: [CustomIngredient]
    ) -> Ingredient? {
        let name = text(engine, CellKey.planner("D3"))
        guard isIngredient(name), name.range(of: #"^\d+\)"#, options: .regularExpression) == nil else {
            return nil
        }
        let description = yeastDescription(engine: engine, customIngredients: customIngredients)
        let temperature = text(engine, CellKey.planner("C44"))
        var weights: [BrewFlavorNote: Double] = [:]
        let rules: [(BrewFlavorNote, [String], Double)] = [
            (.banana, ["banaan*", "banana*"], 0.75),
            (.apple, ["appel*", "apple*"], 0.75),
            (.pepper, ["peper*", "pepper*"], 0.7),
            (.bananaSyrup, ["bananensiroop*", "banana syrup"], 0.75),
        ]
        for (note, terms, score) in rules where containsTerm("\(name) \(description)", terms) {
            weights[note] = score
        }
        if containsUnnegatedTerm("\(name) \(description)", ["zeep*", "soap*", "soapy"], negations: ["geen zeep", "niet zeepachtig", "without soap"]) {
            weights[.soap] = 0.65
        }
        if containsUnnegatedTerm("\(name) \(description)", ["zwavel*", "sulfur*", "sulphur*", "rotte eieren"], negations: ["niet zwavelig", "geen zwavel", "without sulfur", "no sulfur"]) {
            weights[.sulfur] = 0.65
        }
        return Ingredient(
            id: "yeast-main",
            name: name,
            family: .yeast,
            detail: temperature.isEmpty ? "temperatuuradvies —" : "advies \(temperature) °C",
            noteWeights: weights,
            radarContribution: nil,
            addsMineralWater: false
        )
    }

    private static func additiveIngredients(engine: WorkbookEngine) -> [Ingredient] {
        (35...43).compactMap { row in
            let name = text(engine, CellKey.planner("G\(row)"))
            let amount = nonNegative(number(engine, CellKey.planner("J\(row)")))
            guard isIngredient(name), let amount, amount > 0 else {
                return nil
            }
            let unit = text(engine, CellKey.planner("K\(row)"))
            let advice = text(engine, CellKey.planner("AA\(row)"))
            let mineral = containsTerm(
                "\(name) \(advice)",
                ["calcium*", "magnesium*", "chloride*", "sulfaat*", "sulfate*", "brouwzout*", "cacl*", "caso4*", "mgso4*"]
            )
            return Ingredient(
                id: "additive-\(row)",
                name: name,
                family: .additive,
                detail: "\(format(amount, digits: 2)) \(unit)",
                noteWeights: [:],
                radarContribution: nil,
                addsMineralWater: mineral
            )
        }
    }

    private static func yeastDescription(
        engine: WorkbookEngine,
        customIngredients: [CustomIngredient]
    ) -> String {
        let name = text(engine, CellKey.planner("D3"))
        let custom = customIngredients.first {
            $0.category == .yeast && $0.name.caseInsensitiveCompare(name) == .orderedSame
        }
        if let custom {
            return [custom[.notes], custom[.properties]].joined(separator: " ")
        }
        let copied = text(engine, CellKey.planner("G3"))
        if usableDescription(copied) {
            return copied
        }
        return standardDescription(engine, name: name, nameColumn: "X", descriptionColumn: "AB")
    }

    private static func yeastSubtitle(name: String, description: String) -> String {
        let text = "\(name) \(description)"
        if containsUnnegatedTerm(text, ["zwavel*", "sulfur*", "sulphur*"], negations: ["niet zwavelig", "geen zwavel", "without sulfur", "no sulfur"]) {
            return "zwavel mogelijk"
        }
        if containsUnnegatedTerm(text, ["zeep*", "soap*", "soapy"], negations: ["geen zeep", "niet zeepachtig", "without soap"]) {
            return "zeep mogelijk"
        }
        if containsTerm(text, ["fenol*", "phenol*", "kruidnagel", "clove"]) {
            return "fenolisch / kruidig"
        }
        if containsTerm(text, ["fruit*", "ester*", "esters*"]) {
            return "fruity / esters"
        }
        if containsTerm(text, ["neutraal*", "neutral*", "clean*", "zuiver*"]) {
            return "neutraal"
        }
        return "profiel onbekend"
    }

    private static func standardDescription(
        _ engine: WorkbookEngine,
        name: String,
        nameColumn: String,
        descriptionColumn: String
    ) -> String {
        for row in 3...150 {
            let candidate = text(engine, CellKey.info("\(nameColumn)\(row)"))
            if candidate.caseInsensitiveCompare(name) == .orderedSame {
                return text(engine, CellKey.info("\(descriptionColumn)\(row)"))
            }
        }
        return ""
    }

    private static func hopTimingFactor(_ timing: String) -> Double? {
        let normalizedTiming = normalized(timing)
        if containsTerm(normalizedTiming, ["koud*", "dry hop", "dryhop*", "gistvat*", "fermenter*"]) {
            return 1
        }
        if containsTerm(normalizedTiming, ["fwh", "first wort"]) {
            return 0.2
        }
        guard let minutes = Double(normalizedTiming.replacingOccurrences(of: ",", with: ".")), minutes.isFinite, minutes >= 0 else {
            return nil
        }
        switch minutes {
        case 0...10:
            return 1
        case 11...30:
            return 0.75
        case 31...60:
            return 0.4
        default:
            return 0.15
        }
    }

    private static func axis(
        id: String,
        title: String,
        shortTitle: String,
        rawValue: Double?,
        fullScale: Double,
        scaleHint: String,
        display: (Double) -> String
    ) -> BrewProfileAxis {
        let value = rawValue.map { clamped($0 / fullScale) }
        return BrewProfileAxis(
            id: id,
            title: title,
            shortTitle: shortTitle,
            value: value,
            displayValue: rawValue.map(display) ?? "—",
            scaleHint: scaleHint
        )
    }

    private static func text(_ engine: WorkbookEngine, _ key: String) -> String {
        let value = engine.value(forKey: key)
        guard !value.isError else {
            return ""
        }
        return value.textValue.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func number(_ engine: WorkbookEngine, _ key: String) -> Double? {
        let value = engine.value(forKey: key)
        guard !value.isError, let number = value.doubleValue, number.isFinite else {
            return nil
        }
        return number
    }

    private static func nonNegative(_ value: Double?) -> Double? {
        guard let value, value.isFinite, value >= 0 else {
            return nil
        }
        return value
    }

    private static func normalizedShare(_ value: Double?) -> Double? {
        guard let value, value.isFinite, value > 0 else {
            return nil
        }
        return clamped(value > 1.5 ? value / 100 : value)
    }

    private static func isIngredient(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && !trimmed.contains("Kies ") && !trimmed.hasPrefix("Naam ")
    }

    private static func usableDescription(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed != "0" && trimmed != "-" && !trimmed.hasPrefix("Fout ")
    }

    private static func normalized(_ value: String) -> String {
        let folded = value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "nl_NL"))
        var result = ""
        var previousWasSpace = true
        for scalar in folded.unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) {
                result.append(Character(String(scalar)))
                previousWasSpace = false
            } else if !previousWasSpace {
                result.append(" ")
                previousWasSpace = true
            }
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func containsTerm(_ value: String, _ terms: [String]) -> Bool {
        let text = normalized(value)
        let tokens = text.split(separator: " ").map(String.init)
        let padded = " \(text) "
        for term in terms {
            let hasWildcard = term.hasSuffix("*")
            let normalizedTerm = normalized(term)
            if hasWildcard {
                if !normalizedTerm.isEmpty && tokens.contains(where: { $0.hasPrefix(normalizedTerm) }) {
                    return true
                }
            } else if !normalizedTerm.isEmpty && padded.contains(" \(normalizedTerm) ") {
                return true
            }
        }
        return false
    }

    private static func containsUnnegatedTerm(
        _ value: String,
        _ terms: [String],
        negations: [String]
    ) -> Bool {
        guard containsTerm(value, terms) else {
            return false
        }
        let text = normalized(value)
        return !negations.contains { text.contains(normalized($0)) }
    }

    private static func clamped(_ value: Double, minimum: Double = 0) -> Double {
        guard value.isFinite else {
            return minimum
        }
        return min(1, max(minimum, value))
    }

    private static func format(_ value: Double, digits: Int) -> String {
        guard value.isFinite else {
            return "—"
        }
        return String(format: "%.\(digits)f", value).replacingOccurrences(of: ".", with: ",")
    }
}
