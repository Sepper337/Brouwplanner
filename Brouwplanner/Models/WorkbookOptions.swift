import Foundation

struct PickerOption: Identifiable, Equatable {
    let id: String
    let value: String
    let title: String

    init(id: String? = nil, value: String, title: String? = nil) {
        self.id = id ?? value
        self.value = value
        self.title = title ?? value
    }
}

enum WorkbookOptions {
    static let mashProfiles = [
        PickerOption(value: "D", title: "D — eerder droog"),
        PickerOption(value: "M", title: "M — medium"),
        PickerOption(value: "Z", title: "Z — zachter"),
        PickerOption(value: "1", title: "1 — éénstapsmaisch"),
    ]

    static let yesNo = [
        PickerOption(value: "J", title: "Ja"),
        PickerOption(value: "N", title: "Nee"),
    ]

    static let hopForms = [
        PickerOption(value: "PELL", title: "Pellets (PELL)"),
        PickerOption(value: "BLM", title: "Bloemen (BLM)"),
    ]

    static let measurementUnits = [
        PickerOption(value: "°Plato", title: "°Plato"),
        PickerOption(value: "Brix", title: "Brix"),
        PickerOption(value: "S.G.", title: "S.G."),
    ]

    static let measurementInstruments = [
        PickerOption(value: "HYGRO", title: "Hygrometer"),
        PickerOption(value: "REFRAC", title: "Refractometer"),
    ]

    static let bottlingSugars = [
        PickerOption(value: "Kristalsuiker", title: "Kristalsuiker"),
        PickerOption(value: "Dextrose", title: "Dextrose"),
        PickerOption(value: "Rietsuiker", title: "Rietsuiker"),
    ]

    static func ingredients(engine: WorkbookEngine, column: String, rows: ClosedRange<Int>, includePlaceholder: Bool = true) -> [PickerOption] {
        let options: [PickerOption] = rows.compactMap { row in
            let value = engine.displayString(forKey: CellKey.info("\(column)\(row)"))
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                return nil
            }
            if trimmed.contains("Kies ") {
                guard includePlaceholder else {
                    return nil
                }
                return PickerOption(id: "\(column)\(row)", value: value, title: "— Kies —")
            }
            if trimmed.range(of: #"^\d+\)"#, options: .regularExpression) != nil {
                return nil
            }
            return PickerOption(id: "\(column)\(row)", value: value, title: trimmed)
        }
        var seenValues: [String] = []
        return options.filter { option in
            guard !seenValues.contains(where: { $0.caseInsensitiveCompare(option.value) == .orderedSame }) else {
                return false
            }
            seenValues.append(option.value)
            return true
        }
    }
}
