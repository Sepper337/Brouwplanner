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
        try store.save([recipe])
        let loaded = try store.load()
        XCTAssertEqual(loaded, [recipe])
        XCTAssertEqual(loaded.first?.name, "Testbier")
        try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
    }
}

@MainActor
final class AppModelTests: XCTestCase {
    func testCreateEditDuplicateAndDeleteRecipe() throws {
        let store = TestSupport.temporaryStore()
        let model = AppModel(store: store, engine: try TestSupport.makeEngine())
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
    }
}
