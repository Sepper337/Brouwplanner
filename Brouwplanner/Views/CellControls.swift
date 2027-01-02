import SwiftUI

@MainActor
struct CellTextField: View {
    let title: String
    let key: String
    @ObservedObject var model: AppModel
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
                .textInputAutocapitalization(.sentences)
        }
    }
}

@MainActor
struct CellNumberField: View {
    let title: String
    let key: String
    @ObservedObject var model: AppModel

    init(_ title: String, key: String, model: AppModel) {
        self.title = title
        self.key = key
        self.model = model
    }

    var body: some View {
        LabeledContent(title) {
            TextField(title, text: model.numberBinding(forKey: key))
                .keyboardType(.numbersAndPunctuation)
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
    @ObservedObject var model: AppModel
    let options: [PickerOption]

    init(_ title: String, key: String, model: AppModel, options: [PickerOption]) {
        self.title = title
        self.key = key
        self.model = model
        self.options = options
    }

    var body: some View {
        Menu {
            ForEach(displayedOptions) { option in
                Button {
                    model.pickerBinding(forKey: key).wrappedValue = option.value
                } label: {
                    HStack {
                        Text(option.title)
                        if option.value == currentValue {
                            Spacer()
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack {
                Text(title)
                    .foregroundStyle(BrewTheme.text)
                Spacer()
                Text(displayedTitle)
                    .foregroundStyle(BrewTheme.accent)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .foregroundStyle(BrewTheme.accent)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
        .accessibilityValue(displayedTitle)
        .accessibilityHint("Open de opties")
    }

    private var currentValue: String {
        model.engine.value(forKey: key).textValue
    }

    private var displayedTitle: String {
        guard !currentValue.isEmpty else {
            return "— Kies —"
        }
        return displayedOptions.first { $0.value == currentValue }?.title ?? currentValue
    }

    private var displayedOptions: [PickerOption] {
        guard !currentValue.isEmpty, !options.contains(where: { $0.value == currentValue }) else {
            return options
        }
        return options + [PickerOption(id: "current-\(key)", value: currentValue, title: currentValue)]
    }
}

@MainActor
struct CellDatePicker: View {
    let title: String
    let key: String
    @ObservedObject var model: AppModel
    let brewDate: Date?
    let helperText: String?
    @State private var showsDatePicker = false
    @State private var validationMessage: String?

    init(
        _ title: String,
        key: String,
        model: AppModel,
        brewDate: Date? = nil,
        helperText: String? = nil
    ) {
        self.title = title
        self.key = key
        self.model = model
        self.brewDate = brewDate
        self.helperText = helperText
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                Button(displayedDate, action: toggleDatePicker)
                    .foregroundStyle(BrewTheme.accent)
                    .accessibilityHint("Open de kalender")
            }

            if shouldShowHelper, let helperText {
                Text(validationMessage ?? helperText)
                    .font(.caption)
                    .foregroundStyle(helperColor)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if showsDatePicker {
                DatePicker(title, selection: dateSelection, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .frame(maxWidth: 420)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Gereed", action: closeDatePicker)
                    .foregroundStyle(BrewTheme.accent)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var dateSelection: Binding<Date> {
        Binding(
            get: { defaultDate },
            set: { newValue in
                guard BrewDateRules.isBottlingDateValid(newValue, brewDate: brewDate) else {
                    validationMessage = helperText ?? "Kies een datum na de brouwdatum."
                    return
                }
                validationMessage = nil
                model.dateBinding(forKey: key).wrappedValue = newValue
            }
        )
    }

    private var defaultDate: Date {
        if let storedDate = model.date(forKey: key) {
            return storedDate
        }
        if let brewDate {
            return BrewDateRules.minimumBottlingDate(after: brewDate) ?? Date()
        }
        return Date()
    }

    private var displayedDate: String {
        defaultDate.formatted(date: .abbreviated, time: .omitted)
    }

    private var currentValueIsInvalid: Bool {
        guard let currentDate = model.date(forKey: key) else {
            return false
        }
        return !BrewDateRules.isBottlingDateValid(currentDate, brewDate: brewDate)
    }

    private var shouldShowHelper: Bool {
        helperText != nil && (showsDatePicker || validationMessage != nil || currentValueIsInvalid)
    }

    private var helperColor: Color {
        validationMessage != nil || currentValueIsInvalid ? BrewTheme.red : BrewTheme.warning
    }

    private func toggleDatePicker() {
        showsDatePicker.toggle()
        validationMessage = nil
    }

    private func closeDatePicker() {
        showsDatePicker = false
        validationMessage = nil
    }
}

@MainActor
struct CellValue: View {
    let title: String
    let key: String
    @ObservedObject var model: AppModel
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
                .foregroundStyle(model.engine.value(forKey: key).isError ? BrewTheme.red : BrewTheme.text)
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
    @ObservedObject var model: AppModel

    init(_ title: String, key: String, model: AppModel) {
        self.title = title
        self.key = key
        self.model = model
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(BrewTheme.secondaryText)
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
    @ObservedObject var model: AppModel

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
    @ObservedObject var model: AppModel

    var body: some View {
        Button(model.isCustomIngredientProperty(key) ? "Herstel ingrediëntenwaarden" : "Herstel formule of standaard") {
            model.resetCell(key)
        }
        .font(.caption)
        .foregroundStyle(BrewTheme.accent)
        .buttonStyle(.borderless)
    }
}

@MainActor
struct MetricCard: View {
    let title: String
    let value: String
    let color: Color
    let cellKey: String

    init(_ title: String, _ key: String, model: AppModel, unit: String = "", multiplier: Double = 1, fractionDigits: Int = 1, color: Color = .accentColor) {
        self.title = title
        self.color = color
        self.cellKey = key
        let value = model.engine.value(forKey: key)
        if case .number(let number) = value {
            let formatted = String(format: "%.\(fractionDigits)f", number * multiplier)
            self.value = formatted + (unit.isEmpty ? "" : " \(unit)")
        } else {
            self.value = value.displayText + (unit.isEmpty ? "" : " \(unit)")
        }
    }

    var body: some View {
        BrewMetricCard(
            title: title,
            value: value,
            systemImage: "chart.bar.fill",
            color: color,
            cellKey: cellKey
        )
    }
}
