import XCTest
@testable import Brouwplanner

final class RecipeStoreTests: XCTestCase {
    func testRecipeRoundTripPreservesCellsAndDates() throws {
        let store = TestSupport.temporaryStore()
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        var recipe = Recipe(date: date)
        recipe.set(.string("Testbier"), forKey: CellKey.planner("A1"))
        recipe.set(.number(40), forKey: CellKey.planner("B3"))
        recipe.set(.empty, forKey: CellKey.planner("C47"))
        recipe.updatedAt = Date(timeIntervalSince1970: 1_700_000_000.123456)
        try store.save([recipe])
        let loaded = try store.load()
        XCTAssertEqual(loaded, [recipe])
        XCTAssertEqual(loaded.first?.name, "Testbier")
        try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
    }

    func testStoredValueDecodesWorkbookAndLegacyFormats() throws {
        let decoder = JSONDecoder()
        XCTAssertEqual(try decoder.decode(StoredValue.self, from: Data(#"{"number":40}"#.utf8)), .number(40))
        XCTAssertEqual(try decoder.decode(StoredValue.self, from: Data(#"{"string":"Testbier"}"#.utf8)), .string("Testbier"))
        XCTAssertEqual(try decoder.decode(StoredValue.self, from: Data(#"{"bool":true}"#.utf8)), .bool(true))
        XCTAssertEqual(try decoder.decode(StoredValue.self, from: Data("{\"error\":\"#NAME?\"}".utf8)), .error("#NAME?"))
        XCTAssertEqual(try decoder.decode(StoredValue.self, from: Data("\"empty\"".utf8)), .empty)
        XCTAssertEqual(try decoder.decode(StoredValue.self, from: Data(#"{"number":{"_0":40}}"#.utf8)), .number(40))
        XCTAssertEqual(try decoder.decode(StoredValue.self, from: Data(#"{"string":{"_0":"Legacy"}}"#.utf8)), .string("Legacy"))
    }

    func testLoadSupportsLegacyISO8601Dates() throws {
        let store = TestSupport.temporaryStore()
        try FileManager.default.createDirectory(at: store.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent()) }
        let json = """
        [{
            "id": "00000000-0000-0000-0000-000000000001",
            "createdAt": "2023-11-14T22:13:20Z",
            "updatedAt": "2023-11-14T22:13:20Z",
            "cells": {"planner!A1": {"string": "Testbier"}}
        }]
        """
        try Data(json.utf8).write(to: store.fileURL)
        let loaded = try store.load()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.createdAt, Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertEqual(loaded.first?.updatedAt, Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertEqual(loaded.first?.name, "Testbier")
    }
}

@MainActor
final class AppModelTests: XCTestCase {
    func testCreateEditDuplicateAndDeleteRecipe() throws {
        let store = TestSupport.temporaryStore()
        let ingredientStore = TestSupport.temporaryIngredientStore()
        let model = AppModel(store: store, engine: try TestSupport.makeEngine(), ingredientStore: ingredientStore)
        model.createRecipe()
        XCTAssertEqual(model.recipes.count, 1)
        let originalID = try XCTUnwrap(model.selectedRecipeID)
        model.updateCell(CellKey.planner("B3"), .number(40))
        XCTAssertEqual(model.engine.double(forKey: CellKey.planner("L27")), 40)
        let saved = try store.load()
        XCTAssertEqual(saved.first?.cells[CellKey.planner("B3")], .number(40))
        model.duplicateRecipe(originalID)
        XCTAssertEqual(model.recipes.count, 2)
        let copyID = try XCTUnwrap(model.selectedRecipeID)
        model.deleteRecipe(copyID)
        XCTAssertEqual(model.recipes.count, 1)
        try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
        try? FileManager.default.removeItem(at: ingredientStore.fileURL.deletingLastPathComponent())
    }

    func testStandardMaltPickerSelectionPersists() throws {
        let store = TestSupport.temporaryStore()
        let ingredientStore = TestSupport.temporaryIngredientStore()
        defer {
            try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
            try? FileManager.default.removeItem(at: ingredientStore.fileURL.deletingLastPathComponent())
        }
        let model = AppModel(store: store, engine: try TestSupport.makeEngine(), ingredientStore: ingredientStore)
        model.createRecipe()
        let key = CellKey.planner("A8")
        let option = try XCTUnwrap(model.maltOptions.first { !$0.value.contains("Kies ") })
        let binding = model.pickerBinding(forKey: key)

        binding.wrappedValue = option.value

        XCTAssertEqual(binding.wrappedValue, option.value)
        XCTAssertEqual(model.engine.value(forKey: key).textValue, option.value)
        XCTAssertEqual(model.selectedRecipe?.cells[key], .string(option.value))
        XCTAssertEqual(try store.load().first?.cells[key], .string(option.value))
        XCTAssertFalse(model.engine.value(forKey: CellKey.planner("B8")).isError)
    }
}
