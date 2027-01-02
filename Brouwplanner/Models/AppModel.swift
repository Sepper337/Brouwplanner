import SwiftUI

enum DecimalInput {
    static func normalized(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
    }

    static func number(_ text: String) -> Double? {
        var value = normalized(text)
        guard value.contains(where: { $0.isNumber }) else {
            return nil
        }
        if value.hasPrefix("-.") {
            value = "-0" + String(value.dropFirst())
        } else if value.hasPrefix("+.") {
            value = "+0" + String(value.dropFirst())
        } else if value.hasPrefix(".") {
            value = "0" + value
        }
        if value.hasSuffix(".") {
            value += "0"
        }
        guard let number = Double(value), number.isFinite else {
            return nil
        }
        return number
    }

    static func isIncomplete(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed == "-" || trimmed == "+" {
            return true
        }
        guard let last = trimmed.last, last == "." || last == "," else {
            return false
        }
        let prefix = String(trimmed.dropLast())
        if prefix.isEmpty || prefix == "-" || prefix == "+" {
            return true
        }
        guard !prefix.contains(".") && !prefix.contains(",") else {
            return false
        }
        return number(prefix) != nil
    }
}

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case recipes
    case recipe
    case checklist
    case brewSheet
    case catalog
    case help

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .recipes:
            return "Recepten"
        case .recipe:
            return "Bewerken"
        case .checklist:
            return "Checklist"
        case .brewSheet:
            return "Brouwstaat"
        case .catalog:
            return "Catalogus"
        case .help:
            return "Hulp"
        }
    }

    var systemImage: String {
        switch self {
        case .recipes:
            return "books.vertical"
        case .recipe:
            return "slider.horizontal.3"
        case .checklist:
            return "checklist"
        case .brewSheet:
            return "printer"
        case .catalog:
            return "leaf"
        case .help:
            return "questionmark.circle"
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var recipes: [Recipe] = []
    @Published private(set) var customIngredients: [CustomIngredient] = []
    @Published private(set) var catalog: IngredientCatalog
    @Published var selectedRecipeID: Recipe.ID? = nil
    @Published var selectedTab: AppTab = .recipes
    @Published var isBrewDayModePresented = false
    @Published private(set) var saveError: String? = nil
    @Published private(set) var loadError: String? = nil
    @Published var validationMessage: String? = nil

    let engine: WorkbookEngine
    private let store: RecipeStore
    private let ingredientStore: CustomIngredientStore
    private let widgetSnapshotStore: WidgetSnapshotStore?
    private var canModifyRecipes = false
    private var canModifyIngredients = false
    private var decimalDrafts: [String: String] = [:]

    var maltOptions: [PickerOption] {
        ingredientOptions(for: .malt)
    }

    var sugarOptions: [PickerOption] {
        ingredientOptions(for: .sugar)
    }

    var hopOptions: [PickerOption] {
        ingredientOptions(for: .hop)
    }

    var yeastOptions: [PickerOption] {
        ingredientOptions(for: .yeast)
    }

    var additiveOptions: [PickerOption] {
        ingredientOptions(for: .additive)
    }

    var selectedRecipe: Recipe? {
        recipes.first { $0.id == selectedRecipeID }
    }

    var sortedRecipes: [Recipe] {
        recipes.sorted { $0.updatedAt > $1.updatedAt }
    }

    var hasSelectedRecipe: Bool {
        selectedRecipe != nil
    }

    var completedBrewChecklistItemIDs: Set<String> {
        Set(selectedRecipe?.completedBrewChecklistItemIDs ?? [])
    }

    var brewChecklistCompletedCount: Int {
        BrewChecklistCatalog.completedCount(completedIDs: completedBrewChecklistItemIDs)
    }

    var brewChecklistProgress: Double {
        guard !BrewChecklistCatalog.items.isEmpty else {
            return 0
        }
        return Double(brewChecklistCompletedCount) / Double(BrewChecklistCatalog.items.count)
    }

    init(
        store: RecipeStore = RecipeStore(),
        engine: WorkbookEngine? = nil,
        ingredientStore: CustomIngredientStore = CustomIngredientStore(),
        widgetSnapshotStore: WidgetSnapshotStore? = nil
    ) {
        self.store = store
        self.ingredientStore = ingredientStore
        self.widgetSnapshotStore = widgetSnapshotStore
        var initialLoadError: String?
        let resolvedEngine: WorkbookEngine
        if let engine {
            resolvedEngine = engine
        } else {
            do {
                resolvedEngine = try WorkbookEngine()
            } catch {
                resolvedEngine = WorkbookEngine(data: WorkbookData(formatVersion: 1, sheets: [], definedNames: [], comments: [], validations: []))
                initialLoadError = "De rekengegevens konden niet worden geladen: \(error.localizedDescription)"
            }
        }
        self.engine = resolvedEngine
        var loadedRecipes: [Recipe] = []
        var loadedIngredients: [CustomIngredient] = []
        var recipesReadable = true
        var ingredientsReadable = true
        do {
            loadedRecipes = try store.load()
        } catch {
            recipesReadable = false
            let message = "De opgeslagen recepten konden niet worden gelezen: \(error.localizedDescription)"
            initialLoadError = initialLoadError.map { "\($0)\n\(message)" } ?? message
        }
        do {
            loadedIngredients = try ingredientStore.load()
        } catch {
            ingredientsReadable = false
            let message = "De eigen ingrediënten konden niet worden gelezen: \(error.localizedDescription)"
            initialLoadError = initialLoadError.map { "\($0)\n\(message)" } ?? message
        }
        canModifyRecipes = recipesReadable
        canModifyIngredients = ingredientsReadable
        recipes = loadedRecipes
        customIngredients = loadedIngredients
        selectedRecipeID = loadedRecipes.first?.id
        loadError = initialLoadError
        catalog = IngredientCatalog(engine: resolvedEngine, customIngredients: loadedIngredients)
        resolvedEngine.reset(with: loadedRecipes.first?.cells ?? [:])
        saveWidgetSnapshot()
    }

    func createRecipe() {
        guard requireRecipeMutation() else {
            return
        }
        let recipe = Recipe(cells: [
            CellKey.planner("A1"): .string("Nieuw brouwsel"),
            CellKey.brewTable("B2"): .string("Purple Hops"),
        ])
        recipes.insert(recipe, at: 0)
        selectRecipe(recipe.id)
        persist()
    }

    func selectRecipe(_ id: Recipe.ID, showEditor: Bool = true) {
        let recipe = recipes.first { $0.id == id }
        decimalDrafts.removeAll()
        engine.reset(with: recipe?.cells ?? [:])
        selectedRecipeID = id
        validationMessage = nil
        if showEditor {
            selectedTab = .recipe
        }
        objectWillChange.send()
        saveWidgetSnapshot()
    }

    func duplicateRecipe(_ id: Recipe.ID) {
        guard requireRecipeMutation() else {
            return
        }
        guard let recipe = recipes.first(where: { $0.id == id }) else {
            return
        }
        var cells = recipe.cells
        cells[CellKey.planner("A1")] = .string("\(recipe.name) kopie")
        let measurements = recipe.fermentationMeasurements.map {
            FermentationMeasurement(
                date: $0.date,
                specificGravity: $0.specificGravity,
                temperature: $0.temperature
            )
        }
        let copy = Recipe(cells: cells, fermentationMeasurements: measurements)
        recipes.insert(copy, at: 0)
        selectRecipe(copy.id)
        persist()
    }

    func deleteRecipe(_ id: Recipe.ID) {
        guard requireRecipeMutation() else {
            return
        }
        recipes.removeAll { $0.id == id }
        if selectedRecipeID == id {
            selectedRecipeID = recipes.first?.id
            decimalDrafts.removeAll()
            engine.reset(with: selectedRecipe?.cells ?? [:])
        }
        persist()
        objectWillChange.send()
    }

    func showBrewDayMode() {
        guard hasSelectedRecipe else {
            selectedTab = .recipes
            return
        }
        isBrewDayModePresented = true
    }

    func toggleBrewDayStep(_ id: String) {
        guard requireRecipeMutation(), !id.isEmpty, let recipeID = selectedRecipeID else {
            return
        }
        var updatedRecipes = recipes
        guard let index = updatedRecipes.firstIndex(where: { $0.id == recipeID }) else {
            return
        }
        if updatedRecipes[index].completedBrewDayStepIDs.contains(id) {
            updatedRecipes[index].completedBrewDayStepIDs.removeAll { $0 == id }
        } else {
            guard updatedRecipes[index].completedBrewDayStepIDs.count < Recipe.maximumBrewDaySteps else {
                validationMessage = "De brouwdagvoortgang is te groot om op te slaan."
                return
            }
            updatedRecipes[index].completedBrewDayStepIDs.append(id)
        }
        updatedRecipes[index].updatedAt = Date()
        recipes = updatedRecipes
        objectWillChange.send()
        persist()
    }

    func toggleBrewChecklistItem(_ id: String) {
        guard requireRecipeMutation(), BrewChecklistCatalog.itemIDs.contains(id), let recipeID = selectedRecipeID else {
            return
        }
        var updatedRecipes = recipes
        guard let index = updatedRecipes.firstIndex(where: { $0.id == recipeID }) else {
            return
        }
        if updatedRecipes[index].completedBrewChecklistItemIDs.contains(id) {
            updatedRecipes[index].completedBrewChecklistItemIDs.removeAll { $0 == id }
        } else {
            guard updatedRecipes[index].completedBrewChecklistItemIDs.count < Recipe.maximumBrewChecklistItems else {
                validationMessage = "De brouwchecklist is te groot om op te slaan."
                return
            }
            updatedRecipes[index].completedBrewChecklistItemIDs.append(id)
        }
        updatedRecipes[index].updatedAt = Date()
        recipes = updatedRecipes
        objectWillChange.send()
        persist()
    }

    func open(url: URL) {
        guard url.scheme == "brouwplanner" else {
            return
        }
        switch url.host {
        case "brouwdag":
            showBrewDayMode()
        case "brouwstaat":
            selectedTab = .brewSheet
        case "bewerken":
            selectedTab = hasSelectedRecipe ? .recipe : .recipes
        case "checklist":
            selectedTab = .checklist
        default:
            selectedTab = .recipes
        }
        objectWillChange.send()
    }

    @discardableResult
    func addFermentationMeasurement(date: Date, sgText: String, temperatureText: String) -> Bool {
        guard requireRecipeMutation(), let recipeID = selectedRecipeID else {
            return false
        }
        let normalizedSG = sgText.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard let specificGravity = Double(normalizedSG),
              specificGravity.isFinite,
              (0.5...2.0).contains(specificGravity),
              date.timeIntervalSince1970.isFinite else {
            validationMessage = "Voer een geldige SG tussen 0,500 en 2,000 en een geldige meetdatum in."
            return false
        }

        let normalizedTemperature = temperatureText.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        var temperature: Double?
        if !normalizedTemperature.isEmpty {
            guard let parsedTemperature = Double(normalizedTemperature),
                  parsedTemperature.isFinite,
                  (-20...80).contains(parsedTemperature) else {
                validationMessage = "Voer een geldige temperatuur tussen -20 en 80 °C in, of laat het veld leeg."
                return false
            }
            temperature = parsedTemperature
        }

        var updatedRecipes = recipes
        guard let index = updatedRecipes.firstIndex(where: { $0.id == recipeID }) else {
            return false
        }
        guard updatedRecipes[index].fermentationMeasurements.count < Recipe.maximumFermentationMeasurements else {
            validationMessage = "Een recept kan maximaal \(Recipe.maximumFermentationMeasurements) vergistingsmetingen bevatten."
            return false
        }
        updatedRecipes[index].fermentationMeasurements.append(
            FermentationMeasurement(date: date, specificGravity: specificGravity, temperature: temperature)
        )
        updatedRecipes[index].fermentationMeasurements.sort { $0.date < $1.date }
        updatedRecipes[index].updatedAt = Date()
        recipes = updatedRecipes
        validationMessage = nil
        objectWillChange.send()
        persist()
        return true
    }

    func deleteFermentationMeasurement(_ id: FermentationMeasurement.ID) {
        guard requireRecipeMutation(), let recipeID = selectedRecipeID else {
            return
        }
        var updatedRecipes = recipes
        guard let recipeIndex = updatedRecipes.firstIndex(where: { $0.id == recipeID }),
              let measurementIndex = updatedRecipes[recipeIndex].fermentationMeasurements.firstIndex(where: { $0.id == id }) else {
            return
        }
        updatedRecipes[recipeIndex].fermentationMeasurements.remove(at: measurementIndex)
        updatedRecipes[recipeIndex].updatedAt = Date()
        recipes = updatedRecipes
        objectWillChange.send()
        persist()
    }

    @discardableResult
    func saveCustomIngredient(_ ingredient: CustomIngredient) -> Bool {
        guard requireIngredientMutation() else {
            return false
        }
        var candidate = ingredient
        candidate.normalize()
        candidate.updatedAt = Date()
        if let error = candidate.validationError {
            validationMessage = error
            return false
        }
        let duplicate = catalog.groups.flatMap(\.entries).contains { entry in
            entry.id != candidate.catalogID &&
            entry.title.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(candidate.name) == .orderedSame
        }
        guard !duplicate else {
            validationMessage = "Er bestaat al een ingrediënt met deze naam."
            return false
        }
        var updated = customIngredients
        if let index = updated.firstIndex(where: { $0.id == candidate.id }) {
            candidate.createdAt = updated[index].createdAt
            updated[index] = candidate
        } else {
            updated.append(candidate)
        }
        updated.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        do {
            try ingredientStore.save(updated)
        } catch {
            saveError = "De ingrediënten opslaan is mislukt: \(error.localizedDescription)"
            return false
        }
        customIngredients = updated
        catalog = IngredientCatalog(engine: engine, customIngredients: updated)
        validationMessage = nil
        saveError = nil
        objectWillChange.send()
        return true
    }

    @discardableResult
    func deleteCustomIngredient(_ id: CustomIngredient.ID) -> Bool {
        guard requireIngredientMutation() else {
            return false
        }
        guard let index = customIngredients.firstIndex(where: { $0.id == id }) else {
            return false
        }
        var updated = customIngredients
        updated.remove(at: index)
        do {
            try ingredientStore.save(updated)
        } catch {
            saveError = "De ingrediënten opslaan is mislukt: \(error.localizedDescription)"
            return false
        }
        customIngredients = updated
        catalog = IngredientCatalog(engine: engine, customIngredients: updated)
        saveError = nil
        objectWillChange.send()
        return true
    }

    func updateCell(_ key: String, _ value: StoredValue?) {
        updateCells([(key, value)])
    }

    private func updateDecimalCell(_ key: String, _ value: StoredValue?, text: String) {
        updateCells([(key, value)], draftKey: key, draftText: text)
    }

    func resetCell(_ key: String) {
        if isCustomIngredientProperty(key), let nameKey = ingredientNameKey(forPropertyKey: key) {
            selectIngredient(named: engine.value(forKey: nameKey).textValue, forKey: nameKey)
            return
        }
        updateCell(key, nil)
    }

    func isCustomIngredientProperty(_ key: String) -> Bool {
        guard let nameKey = ingredientNameKey(forPropertyKey: key),
              let target = ingredientTarget(forKey: nameKey) else {
            return false
        }
        let name = engine.value(forKey: nameKey).textValue
        return customIngredient(named: name, category: target.category) != nil
    }

    func textBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: { self.engine.displayString(forKey: key) },
            set: { self.updateCell(key, .string($0)) }
        )
    }

    func numberBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: { self.decimalDrafts[key] ?? self.engine.displayString(forKey: key) },
            set: { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    self.validationMessage = nil
                    self.updateDecimalCell(key, .empty, text: text)
                    return
                }
                if DecimalInput.isIncomplete(trimmed) {
                    self.validationMessage = nil
                    self.updateDecimalCell(key, .string(text), text: text)
                    return
                }
                if let number = DecimalInput.number(trimmed) {
                    self.validationMessage = nil
                    self.updateDecimalCell(key, .number(number), text: text)
                } else {
                    self.validationMessage = "Voer een geldig getal in voor \(key)."
                    self.updateDecimalCell(key, .string(text), text: text)
                }
            }
        )
    }

    func flexibleBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: { self.decimalDrafts[key] ?? self.engine.displayString(forKey: key) },
            set: { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    self.updateDecimalCell(key, .empty, text: text)
                    return
                }
                if DecimalInput.isIncomplete(trimmed) {
                    self.updateDecimalCell(key, .string(text), text: text)
                    return
                }
                if let number = DecimalInput.number(trimmed) {
                    self.updateDecimalCell(key, .number(number), text: text)
                } else {
                    self.updateDecimalCell(key, .string(text), text: text)
                }
            }
        )
    }

    func percentageBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: {
                if let draft = self.decimalDrafts[key] {
                    return draft
                }
                let displayed = self.engine.displayString(forKey: key)
                if DecimalInput.isIncomplete(displayed) {
                    return displayed
                }
                guard let number = self.engine.double(forKey: key) else {
                    return displayed
                }
                return ExcelValue.formatNumber(number * 100)
            },
            set: { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    self.updateDecimalCell(key, .empty, text: text)
                    return
                }
                if DecimalInput.isIncomplete(trimmed) {
                    self.validationMessage = nil
                    self.updateDecimalCell(key, .string(text), text: text)
                    return
                }
                guard let number = DecimalInput.number(trimmed) else {
                    self.validationMessage = "Voer een geldig percentage in voor \(key)."
                    return
                }
                self.validationMessage = nil
                self.updateDecimalCell(key, .number(number / 100), text: text)
            }
        )
    }

    func pickerBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: { self.engine.value(forKey: key).textValue },
            set: { self.selectIngredient(named: $0, forKey: key) }
        )
    }

    func dateBinding(forKey key: String) -> Binding<Date> {
        Binding(
            get: { self.date(forKey: key) ?? Date() },
            set: {
                let day = Calendar.current.startOfDay(for: $0)
                self.updateCell(key, .number(Self.excelSerial(for: day)))
            }
        )
    }

    func date(forKey key: String) -> Date? {
        let value = engine.value(forKey: key)
        guard !value.textValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let serial = value.doubleValue else {
            return nil
        }
        return Date(timeInterval: serial * 86_400, since: Self.excelEpoch)
    }

    func clearMessages() {
        saveError = nil
        loadError = nil
    }

    private func ingredientOptions(for category: CustomIngredientCategory) -> [PickerOption] {
        let custom = customIngredients
            .filter { $0.category == category && $0.validationError == nil }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            .map { PickerOption(id: $0.catalogID, value: $0.name, title: "\($0.name) (eigen)") }
        return standardIngredientOptions(for: category) + custom
    }

    private func standardIngredientOptions(for category: CustomIngredientCategory) -> [PickerOption] {
        switch category {
        case .malt:
            return WorkbookOptions.ingredients(engine: engine, column: "H", rows: 3...79)
        case .sugar:
            return WorkbookOptions.ingredients(engine: engine, column: "M", rows: 3...100)
        case .hop:
            return WorkbookOptions.ingredients(engine: engine, column: "R", rows: 3...150)
        case .yeast:
            return WorkbookOptions.ingredients(engine: engine, column: "X", rows: 3...150, includePlaceholder: false)
        case .additive:
            return WorkbookOptions.ingredients(engine: engine, column: "AE", rows: 3...100)
        case .beer:
            return []
        }
    }

    private func isStandardIngredient(named name: String, category: CustomIngredientCategory) -> Bool {
        standardIngredientOptions(for: category).contains {
            $0.value.caseInsensitiveCompare(name) == .orderedSame
        }
    }

    private func selectIngredient(named name: String, forKey key: String) {
        var updates: [(String, StoredValue?)] = [(key, .string(name))]
        guard let target = ingredientTarget(forKey: key) else {
            updateCells(updates)
            return
        }
        let custom = customIngredient(named: name, category: target.category)
        if custom == nil, !isStandardIngredient(named: name, category: target.category) {
            updateCells(updates)
            return
        }
        if target.category == .yeast, target.column == "D", target.row == 3 {
            for cell in ["I5", "O6", "C44", "G3", "L16"] {
                updates.append((CellKey.planner(cell), nil))
            }
            if let custom {
                appendNumber(CellKey.planner("I5"), .maltAttenuation, from: custom, to: &updates)
                appendNumber(CellKey.planner("O6"), .sugarAttenuation, from: custom, to: &updates)
                updates.append((CellKey.planner("C44"), flexibleStoredValue(custom[.temperature])))
                updates.append((CellKey.planner("G3"), .string(custom[.notes])))
                updates.append((CellKey.planner("L16"), .string(custom[.form])))
            }
        } else if target.category == .yeast, target.column == "K", target.row == 53 {
            updates.append((CellKey.planner("AA5"), nil))
            if let custom {
                updates.append((CellKey.planner("AA5"), .string(custom[.notes])))
            }
        } else if target.column == "A", target.category == .malt, (8...18).contains(target.row) {
            appendFermentableUpdates(for: target.row, category: .malt, custom: custom, to: &updates)
        } else if target.column == "A", target.category == .sugar, (19...23).contains(target.row) {
            appendFermentableUpdates(for: target.row, category: .sugar, custom: custom, to: &updates)
        } else if target.column == "A", target.category == .hop, (36...41).contains(target.row) {
            updates.append((CellKey.planner("D\(target.row)"), nil))
            if let helper = Self.hopPropertyCells[target.row] {
                updates.append((CellKey.planner(helper), nil))
            }
            if let custom {
                appendNumber(CellKey.planner("D\(target.row)"), .alpha, from: custom, to: &updates)
                updates.append((CellKey.planner("B\(target.row)"), .string(custom[.form])))
                if let helper = Self.hopPropertyCells[target.row] {
                    updates.append((CellKey.planner(helper), .string(custom[.properties])))
                }
            }
        } else if target.column == "G", target.category == .additive, (35...43).contains(target.row) {
            updates.append((CellKey.planner("K\(target.row)"), nil))
            updates.append((CellKey.planner("AA\(target.row)"), nil))
            if let custom {
                updates.append((CellKey.planner("K\(target.row)"), .string(custom[.unit])))
                updates.append((CellKey.planner("AA\(target.row)"), .string(custom[.advice])))
            }
        }
        updateCells(updates)
    }

    private func customIngredient(named name: String, category: CustomIngredientCategory) -> CustomIngredient? {
        customIngredients.first {
            $0.category == category &&
            $0.validationError == nil &&
            $0.name.caseInsensitiveCompare(name) == .orderedSame
        }
    }

    private func ingredientNameKey(forPropertyKey key: String) -> String? {
        if [CellKey.planner("I5"), CellKey.planner("O6"), CellKey.planner("C44"), CellKey.planner("G3"), CellKey.planner("L16")].contains(key) {
            return CellKey.planner("D3")
        }
        if key == CellKey.planner("AA5") {
            return CellKey.planner("K53")
        }
        guard let address = CellAddress(key), address.sheet == "planner" else {
            return nil
        }
        let column = CellAddress.columnLetters(address.column)
        let row = address.row
        if ["B", "C", "N"].contains(column), (8...23).contains(row) {
            return CellKey.planner("A\(row)")
        }
        if column == "D", (36...41).contains(row) {
            return CellKey.planner("A\(row)")
        }
        if ["K", "AA"].contains(column), (35...43).contains(row) {
            return CellKey.planner("G\(row)")
        }
        return nil
    }

    private func ingredientTarget(forKey key: String) -> (category: CustomIngredientCategory, column: String, row: Int)? {
        guard let address = CellAddress(key), address.sheet == "planner" else {
            return nil
        }
        let column = CellAddress.columnLetters(address.column)
        let row = address.row
        if (column == "D" && row == 3) || (column == "K" && row == 53) {
            return (.yeast, column, row)
        }
        if column == "A" {
            switch row {
            case 8...18:
                return (.malt, column, row)
            case 19...23:
                return (.sugar, column, row)
            case 36...41:
                return (.hop, column, row)
            default:
                break
            }
        }
        if column == "G", (35...43).contains(row) {
            return (.additive, column, row)
        }
        return nil
    }

    private func appendFermentableUpdates(
        for row: Int,
        category: CustomIngredientCategory,
        custom: CustomIngredient?,
        to updates: inout [(String, StoredValue?)]
    ) {
        for column in ["B", "C", "N"] {
            updates.append((CellKey.planner("\(column)\(row)"), nil))
        }
        guard let custom else {
            return
        }
        appendNumber(CellKey.planner("B\(row)"), .yield, from: custom, to: &updates)
        appendNumber(CellKey.planner("C\(row)"), .color, from: custom, to: &updates)
        let property: CustomIngredientPropertyKey = category == .malt ? .correction : .fermentability
        appendNumber(CellKey.planner("N\(row)"), property, from: custom, to: &updates)
    }

    private func appendNumber(
        _ key: String,
        _ property: CustomIngredientPropertyKey,
        from ingredient: CustomIngredient,
        to updates: inout [(String, StoredValue?)]
    ) {
        guard let number = ingredient.number(for: property) else {
            return
        }
        updates.append((key, .number(number)))
    }

    private func flexibleStoredValue(_ text: String) -> StoredValue {
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        if let number = Double(normalized), number.isFinite {
            return .number(number)
        }
        return .string(text)
    }

    private func requireRecipeMutation() -> Bool {
        guard canModifyRecipes else {
            saveError = "Wijzigen is uitgeschakeld omdat de bestaande recepten niet konden worden gelezen. Herstel de opslag en herstart de app."
            return false
        }
        return true
    }

    private func requireIngredientMutation() -> Bool {
        guard canModifyIngredients else {
            saveError = "Wijzigen is uitgeschakeld omdat de bestaande ingrediënten niet konden worden gelezen. Herstel de opslag en herstart de app."
            return false
        }
        return true
    }

    private func updateCells(
        _ updates: [(String, StoredValue?)],
        draftKey: String? = nil,
        draftText: String? = nil
    ) {
        guard requireRecipeMutation() else {
            return
        }
        guard let id = selectedRecipeID else {
            return
        }
        var updatedRecipes = recipes
        guard let index = updatedRecipes.firstIndex(where: { $0.id == id }) else {
            return
        }
        for (key, value) in updates {
            updatedRecipes[index].set(value, forKey: key)
            if key != draftKey {
                decimalDrafts.removeValue(forKey: key)
            }
        }
        if let draftKey, let draftText {
            decimalDrafts[draftKey] = draftText
        }
        engine.reset(with: updatedRecipes[index].cells)
        recipes = updatedRecipes
        objectWillChange.send()
        persist()
    }

    private func persist() {
        guard requireRecipeMutation() else {
            return
        }
        do {
            try store.save(recipes)
            saveError = nil
        } catch {
            saveError = "Opslaan is mislukt: \(error.localizedDescription)"
        }
        saveWidgetSnapshot()
    }

    private func saveWidgetSnapshot() {
        guard let widgetSnapshotStore else {
            return
        }
        guard let recipe = selectedRecipe else {
            widgetSnapshotStore.clear()
            return
        }
        let style = engine.displayString(forKey: CellKey.planner("A2"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let snapshot = WidgetSnapshot(
            recipeName: recipe.name,
            style: style.isEmpty ? "Eigen recept" : style,
            volume: widgetMetric(CellKey.planner("B3"), unit: "L"),
            beginSG: widgetMetric(CellKey.planner("K12"), multiplier: 0.001, digits: 3),
            bitterness: widgetMetric(CellKey.planner("F43"), unit: "IBU"),
            color: widgetMetric(CellKey.planner("F26"), unit: "EBC"),
            updatedAt: recipe.updatedAt
        )
        try? widgetSnapshotStore.save(snapshot)
    }

    private func widgetMetric(
        _ key: String,
        multiplier: Double = 1,
        digits: Int = 1,
        unit: String = ""
    ) -> String {
        let value = engine.value(forKey: key)
        if case .number(let number) = value, number.isFinite {
            let formatted = String(format: "%.\(digits)f", number * multiplier)
            return unit.isEmpty ? formatted : "\(formatted) \(unit)"
        }
        let text = value.displayText
        return unit.isEmpty || text.isEmpty ? text : "\(text) \(unit)"
    }

    private static let hopPropertyCells = [
        36: "AA11",
        37: "AA15",
        38: "AA19",
        39: "AA23",
        40: "AA27",
        41: "AA31",
    ]

    private static let excelEpoch = Date(timeIntervalSince1970: -2_209_161_600)

    private static func excelSerial(for date: Date) -> Double {
        (date.timeIntervalSince(excelEpoch) / 86_400).rounded()
    }
}
