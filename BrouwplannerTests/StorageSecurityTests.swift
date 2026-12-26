import XCTest
@testable import Brouwplanner

@MainActor
final class StorageSecurityTests: XCTestCase {
    func testSecureFileRejectsOversizedReadAndWrite() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("limited.json")
        try Data(repeating: 65, count: 1_025).write(to: url)

        XCTAssertThrowsError(try SecureJSONFile.read(from: url, maxBytes: 1_024)) { error in
            XCTAssertEqual(error.localizedDescription, SecureJSONFileError.fileTooLarge(limit: 1_024).localizedDescription)
        }
        XCTAssertThrowsError(try SecureJSONFile.write(Data(repeating: 65, count: 1_025), to: url, maxBytes: 1_024)) { error in
            XCTAssertEqual(error.localizedDescription, SecureJSONFileError.fileTooLarge(limit: 1_024).localizedDescription)
        }
    }

    func testSecureFileRejectsSymbolicLink() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let target = directory.appendingPathComponent("target.json")
        let link = directory.appendingPathComponent("link.json")
        try Data("{}".utf8).write(to: target)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)

        XCTAssertThrowsError(try SecureJSONFile.read(from: link, maxBytes: 1_024)) { error in
            XCTAssertEqual(error.localizedDescription, SecureJSONFileError.unsupportedFileType.localizedDescription)
        }
        XCTAssertThrowsError(try SecureJSONFile.write(Data("{\"changed\":true}".utf8), to: link, maxBytes: 1_024)) { error in
            XCTAssertEqual(error.localizedDescription, SecureJSONFileError.unsupportedFileType.localizedDescription)
        }
        XCTAssertEqual(try Data(contentsOf: target), Data("{}".utf8))
    }

    func testSecureFileRoundTrip() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("roundtrip.json")
        let payload = Data("{\"ok\":true}".utf8)

        try SecureJSONFile.write(payload, to: url, maxBytes: 1_024)
        XCTAssertEqual(try SecureJSONFile.read(from: url, maxBytes: 1_024), payload)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        if let protection = attributes[.protectionKey] as? FileProtectionType {
            XCTAssertEqual(protection, .complete)
        }
    }

    func testCorruptedRecipeStoreCannotBeOverwritten() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let recipes = RecipeStore(fileURL: directory.appendingPathComponent("recipes.json"))
        let ingredients = CustomIngredientStore(fileURL: directory.appendingPathComponent("ingredients.json"))
        let corrupted = Data("{ niet geldig".utf8)
        try corrupted.write(to: recipes.fileURL)
        let model = AppModel(
            store: recipes,
            engine: try TestSupport.makeEngine(),
            ingredientStore: ingredients
        )

        XCTAssertNotNil(model.loadError)
        model.createRecipe()
        XCTAssertTrue(model.recipes.isEmpty)
        XCTAssertNotNil(model.saveError)
        XCTAssertEqual(try Data(contentsOf: recipes.fileURL), corrupted)
    }

    func testCorruptedIngredientStoreCannotBeOverwritten() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let recipes = RecipeStore(fileURL: directory.appendingPathComponent("recipes.json"))
        let ingredients = CustomIngredientStore(fileURL: directory.appendingPathComponent("ingredients.json"))
        let corrupted = Data("{ niet geldig".utf8)
        try corrupted.write(to: ingredients.fileURL)
        let model = AppModel(
            store: recipes,
            engine: try TestSupport.makeEngine(),
            ingredientStore: ingredients
        )
        let ingredient = CustomIngredient(
            name: "Veilig additief",
            category: .additive,
            values: [.unit: "g"]
        )

        XCTAssertNotNil(model.loadError)
        XCTAssertFalse(model.saveCustomIngredient(ingredient))
        XCTAssertTrue(model.customIngredients.isEmpty)
        XCTAssertNotNil(model.saveError)
        XCTAssertEqual(try Data(contentsOf: ingredients.fileURL), corrupted)
    }

    func testNonFiniteValuesAreRejected() throws {
        for text in ["nan", "NaN", "inf", "-inf", "infinity"] {
            let ingredient = CustomIngredient(
                name: "Ongeldige mout",
                category: .malt,
                values: [.yield: text, .color: "1", .correction: "0"]
            )
            XCTAssertNil(ingredient.number(for: .yield), text)
            XCTAssertNotNil(ingredient.validationError, text)
        }
        XCTAssertThrowsError(try JSONEncoder().encode(StoredValue.number(Double.nan)))
        XCTAssertThrowsError(try JSONEncoder().encode(StoredValue.number(Double.infinity)))
        XCTAssertNil(ExcelValue.number(Double.nan).doubleValue)
        XCTAssertNil(ExcelValue.number(Double.infinity).doubleValue)
        XCTAssertEqual(ExcelValue.formatNumber(Double.nan), "Ongeldig getal")
        XCTAssertThrowsError(try FormulaParser.parse("1e999"))
    }

    func testDateBitPatternsRoundTripExactly() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let createdAt = Date(
            timeIntervalSinceReferenceDate: Double(bitPattern: 4_740_161_591_399_357_934)
        )
        let updatedAt = Date(
            timeIntervalSinceReferenceDate: Double(bitPattern: 4_740_161_591_399_357_935)
        )
        let ingredient = CustomIngredient(
            createdAt: createdAt,
            updatedAt: updatedAt,
            name: "Datumtest",
            category: .additive,
            values: [.unit: "g"]
        )
        var recipe = Recipe(date: createdAt)
        recipe.updatedAt = updatedAt
        let ingredientStore = CustomIngredientStore(
            fileURL: directory.appendingPathComponent("ingredients.json")
        )
        let recipeStore = RecipeStore(
            fileURL: directory.appendingPathComponent("recipes.json")
        )

        try ingredientStore.save([ingredient])
        try recipeStore.save([recipe])
        XCTAssertEqual(try ingredientStore.load(), [ingredient])
        XCTAssertEqual(try recipeStore.load(), [recipe])
    }

    func testPreviousTaggedDateFormatRemainsReadable() throws {
        let data = Data(
            "{\"date\":{\"secondsBitPattern\":\"4745329317312433912\"}}".utf8
        )
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            try StorageDateCoder.decode(from: decoder)
        }

        let box = try decoder.decode(DateBox.self, from: data)
        XCTAssertEqual(
            box.date.timeIntervalSinceReferenceDate.bitPattern,
            4_740_161_591_399_357_936
        )
    }

    func testExtremeColorComponentsAreClamped() throws {
        let cells = [
            WorkbookCell(address: "A1", value: nil, formula: "SETRGB(1e300,-1e300,0)", cached: nil),
            WorkbookCell(address: "Y5", value: .number(Double.greatestFiniteMagnitude), formula: nil, cached: nil),
            WorkbookCell(address: "Y8", value: .number(-Double.greatestFiniteMagnitude), formula: nil, cached: nil),
            WorkbookCell(address: "Y11", value: .number(Double.nan), formula: nil, cached: nil),
            WorkbookCell(address: "Y14", value: .number(0), formula: nil, cached: nil),
        ]
        let workbook = WorkbookData(
            formatVersion: 1,
            sheets: [WorkbookSheet(name: "Planner", maxRow: 14, maxColumn: 25, cells: cells)],
            definedNames: [],
            comments: [],
            validations: []
        )
        let engine = WorkbookEngine(data: workbook)
        let color = BeerColor(engine: engine)

        XCTAssertEqual(engine.value(forKey: CellKey.planner("A1")), .string("#FF0000"))
        XCTAssertEqual(color.red, 255)
        XCTAssertEqual(color.green, 0)
        XCTAssertEqual(color.blue, 255)
        XCTAssertEqual(color.alpha, 0)
        XCTAssertEqual(color.hex, "#FF00FF")
    }

    private func temporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BrouwplannerSecurityTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}

private struct DateBox: Decodable {
    let date: Date
}
