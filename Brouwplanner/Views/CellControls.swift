import SwiftUI

@MainActor
struct CellTextField: View {
    let title: String
    let key: String
    let model: AppModel
    let axis: Axis

    init(_ title: String, key: String, model: AppModel, axis: Axis = .horizontal) {
        self.title = title
        self.key = key
        self.model = model
        self.axis = axis
    }

    var body: some View {
        LabeledContent(title) {
            TextField(title, text: model.textBinding(forKey: key), axis: axis)
                .multilineTextAlignment(axis == .vertical ? .leading : .trailing)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
        }
    }
}

@MainActor
struct CellNumberField: View {
    let title: String
    let key: String
    let model: AppModel

    init(_ title: String, key: String, model: AppModel) {
        self.title = title
        self.key = key
        self.model = model
    }

    var body: some View {
        LabeledContent(title) {
            TextField(title, text: model.numberBinding(forKey: key))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .frame(minWidth: 90)
        }
    }
}

@MainActor
struct CellPicker: View {
    let title: String
    let key: String
    let model: AppModel
    let options: [PickerOption]

    init(_ title: String, key: String, model: AppModel, options: [PickerOption]) {
        self.title = title
        self.key = key
        self.model = model
        self.options = options
    }

    var body: some View {
        Picker(title, selection: model.pickerBinding(forKey: key)) {
            ForEach(displayedOptions) { option in
                Text(option.title).tag(option.value)
            }
        }
    }

    private var displayedOptions: [PickerOption] {
        let current = model.engine.value(forKey: key).textValue
        guard !current.isEmpty, !options.contains(where: { $0.value == current }) else {
            return options
        }
        return options + [PickerOption(id: "current-\(key)", value: current, title: current)]
    }
}

@MainActor
struct CellDatePicker: View {
    let title: String
    let key: String
    let model: AppModel

    init(_ title: String, key: String, model: AppModel) {
        self.title = title
        self.key = key
        self.model = model
    }

    var body: some View {
        DatePicker(title, selection: model.dateBinding(forKey: key), displayedComponents: .date)
    }
}

@MainActor
struct CellValue: View {
    let title: String
    let key: String
    let model: AppModel
    let unit: String?
    let multiplier: Double
    let fractionDigits: Int

    init(_ title: String, key: String, model: AppModel, unit: String? = nil, multiplier: Double = 1, fractionDigits: Int = 2) {
        self.title = title
        self.key = key
        self.model = model
        self.unit = unit
        self.multiplier = multiplier
        self.fractionDigits = fractionDigits
    }

    var body: some View {
        LabeledContent(title) {
            Text(displayValue)
                .foregroundStyle(model.engine.value(forKey: key).isError ? Color.red : Color.primary)
                .multilineTextAlignment(.trailing)
        }
    }

    private var displayValue: String {
        let value = model.engine.value(forKey: key)
        if case .number(let number) = value {
            let formatted = String(format: "%.\(fractionDigits)f", number * multiplier)
            return unit.map { formatted + " " + $0 } ?? formatted
        }
        let text = value.displayText
        return unit.map { text.isEmpty ? text : text + " " + $0 } ?? text
    }
}

@MainActor
struct CellTextBlock: View {
    let title: String
    let key: String
    let model: AppModel

    init(_ title: String, key: String, model: AppModel) {
        self.title = title
        self.key = key
        self.model = model
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(model.engine.displayString(forKey: key))
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
    }
}

@MainActor
struct CellDateValue: View {
    let title: String
    let key: String
    let model: AppModel

    var body: some View {
        LabeledContent(title) {
            Text(displayValue)
        }
    }

    private var displayValue: String {
        guard let date = model.date(forKey: key) else {
            return model.engine.displayString(forKey: key)
        }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}

@MainActor
struct ResetCellButton: View {
    let key: String
    let model: AppModel

    var body: some View {
        Button(model.isCustomIngredientProperty(key) ? "Herstel ingrediëntenwaarden" : "Herstel formule of standaard") {
            model.resetCell(key)
        }
        .font(.caption)
        .buttonStyle(.borderless)
    }
}

@MainActor
struct MetricCard: View {
    let title: String
    let value: String
    let color: Color

    init(_ title: String, _ key: String, model: AppModel, unit: String = "", multiplier: Double = 1, fractionDigits: Int = 1, color: Color = .accentColor) {
        self.title = title
        self.color = color
        let value = model.engine.value(forKey: key)
        if case .number(let number) = value {
            let formatted = String(format: "%.\(fractionDigits)f", number * multiplier)
            self.value = formatted + (unit.isEmpty ? "" : " \(unit)")
        } else {
            self.value = value.displayText + (unit.isEmpty ? "" : " \(unit)")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(color)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
    }
}
