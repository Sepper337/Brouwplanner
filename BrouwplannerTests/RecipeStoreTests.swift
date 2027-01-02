import XCTest
@testable import Brouwplanner

final class RecipeStoreTests: XCTestCase {
    func testRecipeRoundTripPreservesCellsAndDates() throws {
        let store = TestSupport.temporaryStore()
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        var recipe = Recipe(date: date)
        recipe.completedBrewDayStepIDs = ["mash"]
        recipe.completedBrewChecklistItemIDs = ["B2", "F39"]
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
        XCTAssertEqual(loaded.first?.fermentationMeasurements, [])
        XCTAssertEqual(loaded.first?.completedBrewDayStepIDs, [])
        XCTAssertEqual(loaded.first?.completedBrewChecklistItemIDs, [])
    }

    func testFermentationMeasurementsRoundTrip() throws {
        let store = TestSupport.temporaryStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent()) }
        var recipe = Recipe(date: Date(timeIntervalSince1970: 1_700_000_000))
        recipe.fermentationMeasurements = [
            FermentationMeasurement(
                date: Date(timeIntervalSince1970: 1_700_000_100),
                specificGravity: 1.020,
                temperature: 19.5
            ),
        ]

        try store.save([recipe])
        let loaded = try store.load()

        XCTAssertEqual(loaded, [recipe])
        XCTAssertEqual(loaded.first?.fermentationMeasurements.count, 1)
        XCTAssertEqual(loaded.first?.fermentationMeasurements.first?.specificGravity, 1.020)
        XCTAssertEqual(loaded.first?.fermentationMeasurements.first?.temperature, 19.5)
    }

    func testInvalidFermentationMeasurementFailsClosed() throws {
        let store = TestSupport.temporaryStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: store.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let json = """
        [{
            "id": "00000000-0000-0000-0000-000000000001",
            "createdAt": "2023-11-14T22:13:20Z",
            "updatedAt": "2023-11-14T22:13:20Z",
            "cells": {},
            "fermentationMeasurements": [{
                "id": "00000000-0000-0000-0000-000000000002",
                "date": "2023-11-14T22:13:20Z",
                "specificGravity": 99,
                "temperature": 19
            }]
        }]
        """
        try Data(json.utf8).write(to: store.fileURL)

        XCTAssertThrowsError(try store.load()) { error in
            guard case RecipeStore.LoadError.invalidFermentationMeasurements = error else {
                return XCTFail("Onverwachte fout: \(error)")
            }
        }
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

    func testNumericBindingsAcceptBothDecimalSeparators() throws {
        let store = TestSupport.temporaryStore()
        let ingredientStore = TestSupport.temporaryIngredientStore()
        defer {
            try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
            try? FileManager.default.removeItem(at: ingredientStore.fileURL.deletingLastPathComponent())
        }
        let model = AppModel(store: store, engine: try TestSupport.makeEngine(), ingredientStore: ingredientStore)
        model.createRecipe()
        let numberKey = CellKey.planner("C36")
        let percentageKey = CellKey.planner("G2")
        let flexibleKey = CellKey.planner("E36")
        let numberBinding = model.numberBinding(forKey: numberKey)
        let percentageBinding = model.percentageBinding(forKey: percentageKey)
        let flexibleBinding = model.flexibleBinding(forKey: flexibleKey)

        for separator in [".", ","] {
            numberBinding.wrappedValue = "12"
            numberBinding.wrappedValue = "12\(separator)"
            XCTAssertEqual(numberBinding.wrappedValue, "12\(separator)")
            numberBinding.wrappedValue = "12\(separator)5"
            XCTAssertEqual(numberBinding.wrappedValue, "12\(separator)5")
            XCTAssertEqual(model.engine.double(forKey: numberKey), 12.5)
            XCTAssertNil(model.validationMessage)

            percentageBinding.wrappedValue = "75"
            percentageBinding.wrappedValue = "75\(separator)"
            XCTAssertEqual(percentageBinding.wrappedValue, "75\(separator)")
            percentageBinding.wrappedValue = "75\(separator)5"
            XCTAssertEqual(percentageBinding.wrappedValue, "75\(separator)5")
            XCTAssertEqual(model.engine.double(forKey: percentageKey), 0.755, accuracy: 0.000001)
            XCTAssertNil(model.validationMessage)

            flexibleBinding.wrappedValue = "60"
            flexibleBinding.wrappedValue = "60\(separator)"
            XCTAssertEqual(flexibleBinding.wrappedValue, "60\(separator)")
            flexibleBinding.wrappedValue = "60\(separator)5"
            XCTAssertEqual(flexibleBinding.wrappedValue, "60\(separator)5")
            XCTAssertEqual(model.engine.double(forKey: flexibleKey), 60.5)
        }

        numberBinding.wrappedValue = ",5"
        XCTAssertEqual(numberBinding.wrappedValue, ",5")
        XCTAssertEqual(model.engine.double(forKey: numberKey), 0.5)
        XCTAssertFalse(model.engine.value(forKey: CellKey.planner("F36")).isError)
        flexibleBinding.wrappedValue = "FWH"
        XCTAssertEqual(flexibleBinding.wrappedValue, "FWH")
        model.resetCell(numberKey)
        XCTAssertEqual(numberBinding.wrappedValue, model.engine.displayString(forKey: numberKey))
        XCTAssertFalse(DecimalInput.isIncomplete("1,,"))
        XCTAssertFalse(DecimalInput.isIncomplete("1,2,"))
    }

    func testFermentationMeasurementValidationPersistenceAndDuplicate() throws {
        let store = TestSupport.temporaryStore()
        let ingredientStore = TestSupport.temporaryIngredientStore()
        defer {
            try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
            try? FileManager.default.removeItem(at: ingredientStore.fileURL.deletingLastPathComponent())
        }
        let model = AppModel(store: store, engine: try TestSupport.makeEngine(), ingredientStore: ingredientStore)
        model.createRecipe()
        let originalID = try XCTUnwrap(model.selectedRecipeID)
        let date = Date(timeIntervalSince1970: 1_700_000_000)

        XCTAssertTrue(model.addFermentationMeasurement(date: date, sgText: "1,020", temperatureText: "19,5"))
        XCTAssertFalse(model.addFermentationMeasurement(date: date, sgText: "on geld ig", temperatureText: ""))
        XCTAssertEqual(model.selectedRecipe?.fermentationMeasurements.count, 1)
        XCTAssertEqual(try store.load().first?.fermentationMeasurements.count, 1)

        model.duplicateRecipe(originalID)
        XCTAssertEqual(model.selectedRecipe?.fermentationMeasurements.count, 1)
        let measurementID = try XCTUnwrap(model.selectedRecipe?.fermentationMeasurements.first?.id)
        model.deleteFermentationMeasurement(measurementID)
        XCTAssertEqual(model.selectedRecipe?.fermentationMeasurements.count, 0)
    }

    func testBrewDayProgressPersistsAndDeepLinks() throws {
        let store = TestSupport.temporaryStore()
        let ingredientStore = TestSupport.temporaryIngredientStore()
        defer {
            try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
            try? FileManager.default.removeItem(at: ingredientStore.fileURL.deletingLastPathComponent())
        }
        let model = AppModel(store: store, engine: try TestSupport.makeEngine(), ingredientStore: ingredientStore)
        model.createRecipe()

        XCTAssertEqual(
            BrewProcessStep.steps(model: model).map(\.id),
            ["mash", "sparge", "boil", "chill", "ferment", "bottle"]
        )
        model.toggleBrewDayStep("mash")
        XCTAssertEqual(model.selectedRecipe?.completedBrewDayStepIDs, ["mash"])
        XCTAssertEqual(try store.load().first?.completedBrewDayStepIDs, ["mash"])
        model.toggleBrewDayStep("mash")
        XCTAssertEqual(model.selectedRecipe?.completedBrewDayStepIDs, [])

        model.open(url: try XCTUnwrap(URL(string: "brouwplanner://brouwdag")))
        XCTAssertTrue(model.isBrewDayModePresented)
        model.isBrewDayModePresented = false
        model.open(url: try XCTUnwrap(URL(string: "brouwplanner://brouwstaat")))
        XCTAssertEqual(model.selectedTab, .brewSheet)
        model.open(url: try XCTUnwrap(URL(string: "brouwplanner://bewerken")))
        XCTAssertEqual(model.selectedTab, .recipe)
        model.open(url: try XCTUnwrap(URL(string: "https://example.com/brouwstaat")))
        XCTAssertEqual(model.selectedTab, .recipe)
    }

    func testWidgetSnapshotPersistsLocally() throws {
        let store = TestSupport.temporaryStore()
        let ingredientStore = TestSupport.temporaryIngredientStore()
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BrouwplannerWidgetTests-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
            try? FileManager.default.removeItem(at: ingredientStore.fileURL.deletingLastPathComponent())
            try? FileManager.default.removeItem(at: directory)
        }
        let snapshotStore = WidgetSnapshotStore(
            fileURL: directory.appendingPathComponent("widget-snapshot.json")
        )
        let model = AppModel(
            store: store,
            engine: try TestSupport.makeEngine(),
            ingredientStore: ingredientStore,
            widgetSnapshotStore: snapshotStore
        )
        model.createRecipe()
        model.updateCell(CellKey.planner("B3"), .number(40))

        let snapshot = try XCTUnwrap(snapshotStore.load())
        XCTAssertEqual(snapshot.recipeName, "Nieuw brouwsel")
        XCTAssertEqual(snapshot.volume, "40.0 L")

        model.deleteRecipe(try XCTUnwrap(model.selectedRecipeID))
        XCTAssertNil(snapshotStore.load())
    }
}
