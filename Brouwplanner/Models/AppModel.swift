import Foundation
import SwiftUI

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case recipes
    case recipe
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
            return "Recept"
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
    @Published var selectedRecipeID: Recipe.ID? = nil
    @Published var selectedTab: AppTab = .recipes
    @Published private(set) var saveError: String? = nil
    @Published private(set) var loadError: String? = nil
    @Published var validationMessage: String? = nil

    let engine: WorkbookEngine
    lazy var catalog = IngredientCatalog(engine: engine)
    lazy var maltOptions = WorkbookOptions.ingredients(engine: engine, column: "H", rows: 3...79)
    lazy var sugarOptions = WorkbookOptions.ingredients(engine: engine, column: "M", rows: 3...100)
    lazy var hopOptions = WorkbookOptions.ingredients(engine: engine, column: "R", rows: 3...150)
    lazy var yeastOptions = WorkbookOptions.ingredients(engine: engine, column: "X", rows: 3...150, includePlaceholder: false)
    lazy var additiveOptions = WorkbookOptions.ingredients(engine: engine, column: "AE", rows: 3...100)
    private let store: RecipeStore

    var selectedRecipe: Recipe? {
        recipes.first { $0.id == selectedRecipeID }
    }

    var sortedRecipes: [Recipe] {
        recipes.sorted { $0.updatedAt > $1.updatedAt }
    }

    var hasSelectedRecipe: Bool {
        selectedRecipe != nil
    }

    init(store: RecipeStore = RecipeStore(), engine: WorkbookEngine? = nil) {
        self.store = store
        if let engine {
            self.engine = engine
        } else {
            do {
                self.engine = try WorkbookEngine()
            } catch {
                self.engine = WorkbookEngine(data: WorkbookData(formatVersion: 1, sheets: [], definedNames: [], comments: [], validations: []))
                loadError = "De rekengegevens konden niet worden geladen: \(error.localizedDescription)"
            }
        }
        do {
            recipes = try store.load()
        } catch {
            loadError = "De opgeslagen recepten konden niet worden gelezen: \(error.localizedDescription)"
        }
        selectedRecipeID = recipes.first?.id
        self.engine.reset(with: selectedRecipe?.cells ?? [:])
    }

    func createRecipe() {
        let recipe = Recipe(cells: [CellKey.planner("A1"): .string("Nieuw brouwsel")])
        recipes.insert(recipe, at: 0)
        selectRecipe(recipe.id)
        persist()
    }

    func selectRecipe(_ id: Recipe.ID, showEditor: Bool = true) {
        selectedRecipeID = id
        engine.reset(with: selectedRecipe?.cells ?? [:])
        validationMessage = nil
        if showEditor {
            selectedTab = .recipe
        }
        objectWillChange.send()
    }

    func duplicateRecipe(_ id: Recipe.ID) {
        guard let recipe = recipes.first(where: { $0.id == id }) else {
            return
        }
        var cells = recipe.cells
        cells[CellKey.planner("A1")] = .string("\(recipe.name) kopie")
        let copy = Recipe(cells: cells)
        recipes.insert(copy, at: 0)
        selectRecipe(copy.id)
        persist()
    }

    func deleteRecipe(_ id: Recipe.ID) {
        recipes.removeAll { $0.id == id }
        if selectedRecipeID == id {
            selectedRecipeID = recipes.first?.id
            engine.reset(with: selectedRecipe?.cells ?? [:])
        }
        persist()
        objectWillChange.send()
    }

    func updateCell(_ key: String, _ value: StoredValue?) {
        guard let id = selectedRecipeID, let index = recipes.firstIndex(where: { $0.id == id }) else {
            return
        }
        recipes[index].set(value, forKey: key)
        engine.set(value, forKey: key)
        objectWillChange.send()
        persist()
    }

    func resetCell(_ key: String) {
        updateCell(key, nil)
    }

    func textBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: { self.engine.displayString(forKey: key) },
            set: { self.updateCell(key, .string($0)) }
        )
    }

    func numberBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: { self.engine.displayString(forKey: key) },
            set: { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    self.validationMessage = nil
                    self.updateCell(key, .empty)
                    return
                }
                let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
                if let number = Double(normalized) {
                    self.validationMessage = nil
                    self.updateCell(key, .number(number))
                } else {
                    self.validationMessage = "Voer een geldig getal in voor \(key)."
                    self.updateCell(key, .string(text))
                }
            }
        )
    }

    func flexibleBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: { self.engine.displayString(forKey: key) },
            set: { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    self.updateCell(key, .empty)
                    return
                }
                let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
                if let number = Double(normalized) {
                    self.updateCell(key, .number(number))
                } else {
                    self.updateCell(key, .string(text))
                }
            }
        )
    }

    func percentageBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: {
                guard let number = self.engine.double(forKey: key) else {
                    return self.engine.displayString(forKey: key)
                }
                return ExcelValue.formatNumber(number * 100)
            },
            set: { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    self.updateCell(key, .empty)
                    return
                }
                let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
                guard let number = Double(normalized) else {
                    self.validationMessage = "Voer een geldig percentage in voor \(key)."
                    return
                }
                self.validationMessage = nil
                self.updateCell(key, .number(number / 100))
            }
        )
    }

    func pickerBinding(forKey key: String) -> Binding<String> {
        Binding(
            get: { self.engine.value(forKey: key).textValue },
            set: { self.updateCell(key, .string($0)) }
        )
    }

    func dateBinding(forKey key: String) -> Binding<Date> {
        Binding(
            get: { self.date(forKey: key) ?? Date() },
            set: { self.updateCell(key, .number(Self.excelSerial(for: $0))) }
        )
    }

    func date(forKey key: String) -> Date? {
        guard let serial = engine.double(forKey: key) else {
            return nil
        }
        return Date(timeInterval: serial * 86_400, since: Self.excelEpoch)
    }

    func clearMessages() {
        saveError = nil
        loadError = nil
    }

    private func persist() {
        do {
            try store.save(recipes)
            saveError = nil
        } catch {
            saveError = "Opslaan is mislukt: \(error.localizedDescription)"
        }
    }

    private static let excelEpoch = Date(timeIntervalSince1970: -2_209_161_600)

    private static func excelSerial(for date: Date) -> Double {
        (date.timeIntervalSince(excelEpoch) / 86_400).rounded()
    }
}
