import XCTest
@testable import Brouwplanner

final class BrewChecklistTests: XCTestCase {
    func testCatalogMatchesExpectedBrewSequence() {
        let items = BrewChecklistCatalog.items
        XCTAssertEqual(items.count, 61)
        XCTAssertEqual(Set(items.map(\.id)).count, 61)
        XCTAssertEqual(
            items.map(\.id),
            [
                "B2", "C2", "D2", "E2", "B4", "D4", "B5", "B6", "B7",
                "B9", "D9", "B10", "D10", "B12", "B13", "B15", "F15", "B16", "C16", "B17", "D17", "F17",
                "C19", "C20", "E20", "B21", "C21", "B22", "C22", "F22",
                "B24", "C24", "D24", "F24", "B25", "C25", "E25", "F25", "B27", "F27", "B28", "B29", "B31", "F31", "B32", "E32", "F32",
                "F33", "F34", "E35", "F35", "E36", "F36", "E37", "E38", "F38", "F39",
                "B43", "C43", "D43", "F43",
            ]
        )
        XCTAssertEqual(
            BrewChecklistPhase.allCases.map { BrewChecklistCatalog.items(for: $0).count },
            [9, 13, 8, 17, 10, 4]
        )
        XCTAssertEqual(
            BrewChecklistEquipment.allCases.map { equipment in
                items.filter { $0.equipment == equipment }.count
            },
            [22, 9, 7, 8, 15]
        )
        XCTAssertEqual(items.first?.title, "uitkuisen water/dreft")
        XCTAssertEqual(items.first { $0.id == "F25" }?.title, "korrelgist activeren")
        XCTAssertEqual(items.first { $0.id == "F38" }?.title, "densiteitsmeting (& pH-meting)")
        XCTAssertEqual(items.last?.title, "vloer/materialen kuisen")
        XCTAssertTrue(items.allSatisfy { !$0.title.isEmpty })
    }

    func testInvalidChecklistProgressFailsClosed() throws {
        let store = TestSupport.temporaryStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: store.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let json = """
        [{
            "id": "00000000-0000-0000-0000-000000000001",
            "createdAt": "2023-11-14T22:13:20Z",
            "updatedAt": "2023-11-14T22:13:20Z",
            "cells": {},
            "completedBrewChecklistItemIDs": ["ONBEKEND"]
        }]
        """
        try Data(json.utf8).write(to: store.fileURL)

        XCTAssertThrowsError(try store.load()) { error in
            guard case RecipeStore.LoadError.invalidBrewChecklistProgress = error else {
                return XCTFail("Onverwachte fout: \(error)")
            }
        }
    }
}

@MainActor
final class BrewChecklistModelTests: XCTestCase {
    func testChecklistProgressPersistsAndDeepLink() throws {
        let store = TestSupport.temporaryStore()
        let ingredientStore = TestSupport.temporaryIngredientStore()
        defer {
            try? FileManager.default.removeItem(at: store.fileURL.deletingLastPathComponent())
            try? FileManager.default.removeItem(at: ingredientStore.fileURL.deletingLastPathComponent())
        }
        let model = AppModel(store: store, engine: try TestSupport.makeEngine(), ingredientStore: ingredientStore)
        model.createRecipe()
        let originalID = try XCTUnwrap(model.selectedRecipeID)

        model.toggleBrewChecklistItem("B2")
        model.toggleBrewChecklistItem("F25")
        XCTAssertEqual(model.completedBrewChecklistItemIDs, Set(["B2", "F25"]))
        XCTAssertEqual(model.brewChecklistCompletedCount, 2)
        XCTAssertEqual(try store.load().first?.completedBrewChecklistItemIDs, ["B2", "F25"])

        model.toggleBrewChecklistItem("B2")
        XCTAssertEqual(model.completedBrewChecklistItemIDs, Set(["F25"]))
        model.toggleBrewChecklistItem("ONBEKEND")
        XCTAssertEqual(model.brewChecklistCompletedCount, 1)

        model.open(url: try XCTUnwrap(URL(string: "brouwplanner://checklist")))
        XCTAssertEqual(model.selectedTab, .checklist)

        model.duplicateRecipe(originalID)
        XCTAssertEqual(model.selectedRecipe?.completedBrewChecklistItemIDs, [])
        XCTAssertEqual(model.brewChecklistCompletedCount, 0)
    }
}
