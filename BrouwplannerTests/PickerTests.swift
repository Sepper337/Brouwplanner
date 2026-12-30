import Combine
import XCTest
@testable import Brouwplanner

@MainActor
final class PickerTests: XCTestCase {
    func testPickerOptionsHaveUniqueIDsAndValues() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }

        func assertUnique(_ options: [PickerOption], _ label: String) {
            XCTAssertEqual(options.count, Set(options.map(\.id)).count, "\(label): dubbele picker-ID")
            var seenValues: [String] = []
            for option in options {
                XCTAssertFalse(
                    seenValues.contains { $0.caseInsensitiveCompare(option.value) == .orderedSame },
                    "\(label): dubbele pickertag \(option.value)"
                )
                seenValues.append(option.value)
            }
        }

        let groups = [
            model.maltOptions,
            model.sugarOptions,
            model.hopOptions,
            model.yeastOptions,
            model.additiveOptions,
            WorkbookOptions.mashProfiles,
            WorkbookOptions.yesNo,
            WorkbookOptions.hopForms,
            WorkbookOptions.measurementUnits,
            WorkbookOptions.measurementInstruments,
            WorkbookOptions.bottlingSugars,
        ]
        for options in groups {
            assertUnique(options, "Receptpicker")
        }
        for category in CustomIngredientCategory.allCases {
            assertUnique(CustomIngredientPropertyKey.form.options(for: category), "Eigenschapspicker")
        }
        let categories = CustomIngredientCategory.allCases
        XCTAssertEqual(categories.count, Set(categories.map(\.id)).count)
    }

    func testNewRecipeStartsWithMaltPlaceholder() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        model.createRecipe()
        let key = CellKey.planner("A8")
        let placeholder = try XCTUnwrap(model.maltOptions.first { $0.value.contains("Kies ") })

        XCTAssertEqual(model.selectedRecipe?.cells.count, 2)
        XCTAssertNil(model.selectedRecipe?.cells[key])
        XCTAssertEqual(model.engine.value(forKey: key).textValue, placeholder.value)
    }

    func testNewRecipeUsesTodayAndPurpleHopsDefaults() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        model.createRecipe()
        let brewHouseKey = CellKey.brewTable("B2")
        let brewDateKey = CellKey.planner("K1")

        XCTAssertEqual(model.selectedRecipe?.cells[brewHouseKey], .string("Purple Hops"))
        XCTAssertNil(model.date(forKey: brewDateKey))
        let defaultDate = model.dateBinding(forKey: brewDateKey).wrappedValue
        XCTAssertTrue(Calendar.current.isDate(defaultDate, inSameDayAs: Date()))

        let tomorrow = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: 1, to: Date()))
        model.dateBinding(forKey: brewDateKey).wrappedValue = tomorrow
        let storedDate = try XCTUnwrap(model.date(forKey: brewDateKey))
        XCTAssertTrue(Calendar.current.isDate(storedDate, inSameDayAs: tomorrow))
    }

    func testBottlingDateMustBeAfterBrewDate() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Brussels"))
        let brewDate = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 30)))
        let before = try XCTUnwrap(calendar.date(byAdding: .day, value: -1, to: brewDate))
        let after = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: brewDate))

        XCTAssertFalse(BrewDateRules.isBottlingDateValid(brewDate, brewDate: brewDate, calendar: calendar))
        XCTAssertFalse(BrewDateRules.isBottlingDateValid(before, brewDate: brewDate, calendar: calendar))
        XCTAssertTrue(BrewDateRules.isBottlingDateValid(after, brewDate: brewDate, calendar: calendar))
        XCTAssertTrue(BrewDateRules.isBottlingDateValid(brewDate, brewDate: nil, calendar: calendar))

        let minimum = try XCTUnwrap(BrewDateRules.minimumBottlingDate(after: brewDate, calendar: calendar))
        XCTAssertTrue(calendar.isDate(minimum, inSameDayAs: after))
    }

    func testPickerUpdateNeverPublishesStaleSelection() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        model.createRecipe()
        let key = CellKey.planner("A8")
        let option = try XCTUnwrap(model.maltOptions.first { !$0.value.contains("Kies ") })
        var publishedValues: [String] = []
        let cancellable = model.objectWillChange.sink { _ in
            publishedValues.append(model.engine.value(forKey: key).textValue)
        }
        let binding = model.pickerBinding(forKey: key)

        binding.wrappedValue = option.value
        cancellable.cancel()

        XCTAssertFalse(publishedValues.isEmpty)
        XCTAssertTrue(
            publishedValues.allSatisfy { $0 == option.value },
            "Verouderde selectie gepubliceerd: \(publishedValues)"
        )
    }

    func testRecipeSelectionNeverPublishesStaleEngineValues() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        let key = CellKey.planner("A8")
        let options = model.maltOptions.filter { !$0.value.contains("Kies ") }
        let firstOption = try XCTUnwrap(options.first)
        let secondOption = try XCTUnwrap(options.dropFirst().first)

        model.createRecipe()
        let firstRecipeID = try XCTUnwrap(model.selectedRecipeID)
        model.pickerBinding(forKey: key).wrappedValue = firstOption.value
        model.createRecipe()
        model.pickerBinding(forKey: key).wrappedValue = secondOption.value

        var publishedValues: [String] = []
        let cancellable = model.objectWillChange.sink { _ in
            publishedValues.append(model.engine.value(forKey: key).textValue)
        }
        model.selectRecipe(firstRecipeID)
        cancellable.cancel()

        XCTAssertFalse(publishedValues.isEmpty)
        XCTAssertTrue(
            publishedValues.allSatisfy { $0 == firstOption.value },
            "Verouderde receptwaarden gepubliceerd: \(publishedValues)"
        )
    }

    func testRepresentativePickerSelectionsRoundTrip() throws {
        let (model, recipes, ingredients) = try makeModel()
        defer { cleanup(recipes, ingredients) }
        model.createRecipe()
        let groups: [(key: String, options: [PickerOption])] = [
            (CellKey.planner("A8"), model.maltOptions),
            (CellKey.planner("A19"), model.sugarOptions),
            (CellKey.planner("A36"), model.hopOptions),
            (CellKey.planner("B36"), WorkbookOptions.hopForms),
            (CellKey.planner("D3"), model.yeastOptions),
            (CellKey.planner("K53"), model.yeastOptions),
            (CellKey.brewTable("K52"), model.yeastOptions),
            (CellKey.planner("G35"), model.additiveOptions),
            (CellKey.planner("B5"), WorkbookOptions.mashProfiles),
            (CellKey.planner("E5"), WorkbookOptions.yesNo),
            (CellKey.planner("B47"), WorkbookOptions.measurementUnits),
            (CellKey.planner("C49"), WorkbookOptions.measurementInstruments),
            (CellKey.planner("H49"), WorkbookOptions.measurementUnits),
            (CellKey.planner("B54"), WorkbookOptions.bottlingSugars),
            (CellKey.planner("G54"), WorkbookOptions.yesNo),
        ]

        for group in groups {
            guard !group.options.isEmpty else {
                continue
            }
            let indices = Set([0, group.options.count / 2, group.options.count - 1])
            for index in indices {
                let option = group.options[index]
                let binding = model.pickerBinding(forKey: group.key)
                binding.wrappedValue = option.value
                XCTAssertEqual(binding.wrappedValue, option.value, "\(group.key): \(option.title)")
                XCTAssertEqual(
                    model.selectedRecipe?.cells[group.key],
                    .string(option.value),
                    "\(group.key): \(option.title)"
                )
            }
        }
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
