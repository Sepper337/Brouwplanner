import XCTest
@testable import Brouwplanner

@MainActor
final class CustomIngredientTests: XCTestCase {
    func testStoreRoundTripPreservesPropertiesAndDates() throws {
        let store = TestSupport.temporaryIngredientStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent()) }
        let ingredient = CustomIngredient(
            createdAt: Date(timeIntervalSince1970: 1_700_000_000.123456),
            updatedAt: Date(timeIntervalSince1970: 1_700_000_100.654321),
            name: "Eigen mout",
            category: .malt,
            values: [.yield: "81,5", .color: "12", .correction: "3", .notes: "Eigen nota"]
        )
        try store.save([ingredient])
        let loaded = try store.load()
        XCTAssertEqual(loaded, [ingredient])
        XCTAssertEqual(loaded.first?.number(for: .yield), 81.5)
        XCTAssertEqual(loaded.first?.number(for: .color), 12)
        XCTAssertEqual(loaded.first?[.notes], "Eigen nota")
    }

    func testCatalogAppendsCustomIngredientsWithoutChangingDefaults() throws {
        let engine = try TestSupport.makeEngine()
        let ingredient = CustomIngredient(
            name: "Eigen mout",
            category: .malt,
            values: [.yield: "81", .color: "12", .correction: "3"]
        )
        let catalog = IngredientCatalog(engine: engine, customIngredients: [ingredient])
        XCTAssertEqual(catalog.groups.map { $0.entries.count }, [54, 43, 28, 45, 106, 29, 1])
        let entry = try XCTUnwrap(catalog.groups.last?.entries.first)
        XCTAssertEqual(entry.id, ingredient.catalogID)
        XCTAssertEqual(entry.title, "Eigen mout")
        XCTAssertTrue(entry.details.contains { $0.label == "Opbrengst (%)" && $0.value == "81" })
        XCTAssertTrue(entry.details.contains { $0.label == "Vergistingscorrectie (%)" && $0.value == "3" })
    }

    func testSaveValidatesPersistsAndDeletesCustomIngredients() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        let ingredient = CustomIngredient(
            name: "  Eigen mout  ",
            category: .malt,
            values: [.yield: "81", .color: "12", .correction: "3"]
        )
        XCTAssertTrue(model.saveCustomIngredient(ingredient))
        XCTAssertEqual(model.customIngredients.count, 1)
        XCTAssertEqual(model.customIngredients.first?.name, "Eigen mout")
        let loadedIngredients = try ingredients.load()
        let persisted = try XCTUnwrap(loadedIngredients.first)
        let current = try XCTUnwrap(model.customIngredients.first)
        XCTAssertEqual(loadedIngredients.count, 1)
        XCTAssertEqual(persisted.id, current.id)
        XCTAssertEqual(
            persisted.createdAt.timeIntervalSinceReferenceDate.bitPattern,
            current.createdAt.timeIntervalSinceReferenceDate.bitPattern
        )
        XCTAssertEqual(
            persisted.updatedAt.timeIntervalSinceReferenceDate.bitPattern,
            current.updatedAt.timeIntervalSinceReferenceDate.bitPattern
        )
        XCTAssertEqual(persisted.name, current.name)
        XCTAssertEqual(persisted.category, current.category)
        XCTAssertEqual(persisted.values, current.values)
        XCTAssertEqual(loadedIngredients, model.customIngredients)

        let duplicate = CustomIngredient(
            name: "eigen mout",
            category: .hop,
            values: [.alpha: "5", .form: "PELL"]
        )
        XCTAssertFalse(model.saveCustomIngredient(duplicate))
        XCTAssertEqual(model.validationMessage, "Er bestaat al een ingrediënt met deze naam.")
        XCTAssertEqual(model.customIngredients.count, 1)

        let invalid = CustomIngredient(
            name: "Ongeldige mout",
            category: .malt,
            values: [.yield: "geen getal", .color: "12", .correction: "3"]
        )
        XCTAssertFalse(model.saveCustomIngredient(invalid))
        XCTAssertEqual(model.customIngredients.count, 1)

        let id = try XCTUnwrap(model.customIngredients.first?.id)
        XCTAssertTrue(model.deleteCustomIngredient(id))
        XCTAssertTrue(model.customIngredients.isEmpty)
        XCTAssertTrue(try ingredients.load().isEmpty)
    }

    func testCustomFermentablesApplyPropertiesAndRestoreDefaultFormulas() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        model.createRecipe()
        let defaultMalt = try XCTUnwrap(model.maltOptions.first { !$0.value.contains("Kies ") }).value
        let defaultSugar = try XCTUnwrap(model.sugarOptions.first { !$0.value.contains("Kies ") }).value
        let malt = CustomIngredient(
            name: "Eigen mout",
            category: .malt,
            values: [.yield: "81", .color: "12", .correction: "3"]
        )
        let sugar = CustomIngredient(
            name: "Eigen suiker",
            category: .sugar,
            values: [.yield: "100", .color: "0", .fermentability: "95"]
        )
        XCTAssertTrue(model.saveCustomIngredient(malt))
        XCTAssertTrue(model.saveCustomIngredient(sugar))

        model.pickerBinding(forKey: CellKey.planner("A8")).wrappedValue = "Eigen mout"
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("B8")), 81)
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("C8")), 12)
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("N8")), 3)
        XCTAssertTrue(model.isCustomIngredientProperty(CellKey.planner("B8")))
        model.resetCell(CellKey.planner("B8"))
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("B8")), 81)
        model.updateCell(CellKey.planner("D8"), .number(5))
        XCTAssertFalse(model.engine.value(forKey: CellKey.planner("E8")).isError)
        XCTAssertFalse(model.engine.value(forKey: CellKey.planner("I8")).isError)

        model.pickerBinding(forKey: CellKey.planner("A19")).wrappedValue = "Eigen suiker"
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("B19")), 100)
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("C19")), 0)
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("N19")), 95)
        model.updateCell(CellKey.planner("D19"), .number(1))
        XCTAssertFalse(model.engine.value(forKey: CellKey.planner("E19")).isError)
        XCTAssertFalse(model.engine.value(forKey: CellKey.planner("I19")).isError)

        model.pickerBinding(forKey: CellKey.planner("A8")).wrappedValue = defaultMalt
        model.pickerBinding(forKey: CellKey.planner("A19")).wrappedValue = defaultSugar
        for key in ["B8", "C8", "N8", "B19", "C19", "N19"] {
            let cellKey = CellKey.planner(key)
            XCTAssertNil(model.selectedRecipe?.cells[cellKey], key)
            XCTAssertFalse(model.engine.value(forKey: cellKey).isError, key)
        }
    }

    func testCustomHopAndAdditiveApplyPropertiesAndRestoreDefaultFormulas() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        model.createRecipe()
        let defaultHop = try XCTUnwrap(model.hopOptions.first { !$0.value.contains("Kies ") }).value
        let defaultAdditive = try XCTUnwrap(model.additiveOptions.first { !$0.value.contains("Kies ") }).value
        let hop = CustomIngredient(
            name: "Eigen hop",
            category: .hop,
            values: [.alpha: "5,5", .form: "PELL", .properties: "Citrus", .substitutes: "Andere hop", .beerType: "IPA"]
        )
        let additive = CustomIngredient(
            name: "Eigen additief",
            category: .additive,
            values: [.unit: "g/L", .advice: "Voeg aan het einde toe", .notes: "Eigen nota"]
        )
        XCTAssertTrue(model.saveCustomIngredient(hop))
        XCTAssertTrue(model.saveCustomIngredient(additive))

        model.pickerBinding(forKey: CellKey.planner("A36")).wrappedValue = "Eigen hop"
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("D36")), 5.5)
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("B36")), "PELL")
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("AA11")), "Citrus")
        XCTAssertTrue(model.isCustomIngredientProperty(CellKey.planner("D36")))
        model.resetCell(CellKey.planner("D36"))
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("D36")), 5.5)
        model.updateCell(CellKey.planner("C36"), .number(10))
        model.updateCell(CellKey.planner("E36"), .number(60))
        XCTAssertFalse(model.engine.value(forKey: CellKey.planner("F36")).isError)

        model.pickerBinding(forKey: CellKey.planner("G35")).wrappedValue = "Eigen additief"
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("K35")), "g/L")
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("AA35")), "Voeg aan het einde toe")

        model.pickerBinding(forKey: CellKey.planner("A36")).wrappedValue = defaultHop
        model.pickerBinding(forKey: CellKey.planner("G35")).wrappedValue = defaultAdditive
        for key in ["D36", "AA11", "K35", "AA35"] {
            let cellKey = CellKey.planner(key)
            XCTAssertNil(model.selectedRecipe?.cells[cellKey], key)
            XCTAssertFalse(model.engine.value(forKey: cellKey).isError, key)
        }
    }

    func testCustomYeastAppliesPropertiesAndRestoreDefaultFormulas() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        model.createRecipe()
        let defaultYeast = model.engine.displayString(forKey: CellKey.planner("D3"))
        let defaultBottlingYeast = model.engine.displayString(forKey: CellKey.planner("K53"))
        let defaultMaltAttenuation = model.engine.double(forKey: CellKey.planner("I5"))
        let defaultSugarAttenuation = model.engine.double(forKey: CellKey.planner("O6"))
        let defaultTemperature = model.engine.displayString(forKey: CellKey.planner("C44"))
        let defaultDescription = model.engine.displayString(forKey: CellKey.planner("G3"))
        let defaultForm = model.engine.displayString(forKey: CellKey.planner("L16"))
        let yeast = CustomIngredient(
            name: "Eigen gist",
            category: .yeast,
            values: [
                .maltAttenuation: "80",
                .sugarAttenuation: "105",
                .temperature: "18...22",
                .form: "k",
                .notes: "Eigen gistnota",
            ]
        )
        XCTAssertTrue(model.saveCustomIngredient(yeast))

        model.pickerBinding(forKey: CellKey.planner("D3")).wrappedValue = "Eigen gist"
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("I5")), 80)
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("O6")), 105)
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("C44")), "18...22")
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("G3")), "Eigen gistnota")
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("L16")), "k")
        XCTAssertTrue(model.isCustomIngredientProperty(CellKey.planner("I5")))
        model.resetCell(CellKey.planner("I5"))
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("I5")), 80)
        XCTAssertFalse(model.engine.value(forKey: CellKey.planner("I26")).isError)

        model.pickerBinding(forKey: CellKey.planner("K53")).wrappedValue = "Eigen gist"
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("AA5")), "Eigen gistnota")

        model.pickerBinding(forKey: CellKey.planner("D3")).wrappedValue = defaultYeast
        model.pickerBinding(forKey: CellKey.planner("K53")).wrappedValue = defaultBottlingYeast
        for key in ["I5", "O6", "C44", "G3", "L16", "AA5"] {
            XCTAssertNil(model.selectedRecipe?.cells[CellKey.planner(key)], key)
        }
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("I5")), defaultMaltAttenuation)
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("O6")), defaultSugarAttenuation)
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("C44")), defaultTemperature)
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("G3")), defaultDescription)
        XCTAssertEqual(model.engine.displayString(forKey: CellKey.planner("L16")), defaultForm)
    }

    func testDeletingCustomIngredientKeepsCopiedRecipeValues() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        model.createRecipe()
        let malt = CustomIngredient(
            name: "Eigen mout",
            category: .malt,
            values: [.yield: "81", .color: "12", .correction: "3"]
        )
        XCTAssertTrue(model.saveCustomIngredient(malt))
        model.pickerBinding(forKey: CellKey.planner("A8")).wrappedValue = "Eigen mout"
        XCTAssertTrue(model.deleteCustomIngredient(malt.id))
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("B8")), 81)
        XCTAssertEqual(model.selectedRecipe?.cells[CellKey.planner("B8")], .number(81))
        XCTAssertFalse(model.maltOptions.contains { $0.value == "Eigen mout" })
        model.pickerBinding(forKey: CellKey.planner("A8")).wrappedValue = "Eigen mout"
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("B8")), 81)
        XCTAssertEqual(model.selectedRecipe?.cells[CellKey.planner("B8")], .number(81))
    }

    private func makeModel() throws -> (AppModel, RecipeStore, CustomIngredientStore) {
        let recipes = TestSupport.temporaryStore()
        let ingredients = TestSupport.temporaryIngredientStore()
        let model = AppModel(
            store: recipes,
            engine: try TestSupport.makeEngine(),
            ingredientStore: ingredients
        )
        return (model, recipes, ingredients)
    }

    private func cleanup(_ recipes: RecipeStore, _ ingredients: CustomIngredientStore) {
        try? FileManager.default.removeItem(at: recipes.fileURL.deletingLastPathComponent())
        try? FileManager.default.removeItem(at: ingredients.fileURL.deletingLastPathComponent())
    }
}
