import Foundation
@testable import Brouwplanner

enum TestSupport {
    static var workbookURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Brouwplanner/Resources/workbook.json")
    }

    static func loadWorkbook() throws -> WorkbookData {
        try JSONDecoder().decode(WorkbookData.self, from: Data(contentsOf: workbookURL))
    }

    static func makeEngine() throws -> WorkbookEngine {
        WorkbookEngine(data: try loadWorkbook())
    }

    static func temporaryStore() -> RecipeStore {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BrouwplannerTests-\(UUID().uuidString)", isDirectory: true)
        return RecipeStore(fileURL: directory.appendingPathComponent("recipes.json"))
    }

    static func temporaryIngredientStore() -> CustomIngredientStore {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BrouwplannerTests-\(UUID().uuidString)", isDirectory: true)
        return CustomIngredientStore(fileURL: directory.appendingPathComponent("custom-ingredients.json"))
    }
}
