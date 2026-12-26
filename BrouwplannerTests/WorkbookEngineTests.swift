import XCTest
@testable import Brouwplanner

@MainActor
final class WorkbookEngineTests: XCTestCase {
    func testWorkbookLoadsEveryCellAndFormula() throws {
        let engine = try TestSupport.makeEngine()
        XCTAssertEqual(engine.cellCount, 2650)
        XCTAssertEqual(engine.formulaCount, 563)
        XCTAssertEqual(engine.data.definedNames.count, 79)
        XCTAssertEqual(engine.data.comments.count, 37)
        XCTAssertEqual(engine.data.validations.count, 27)
        XCTAssertTrue(engine.loadIssues.isEmpty, engine.loadIssues.joined(separator: "\n"))
        XCTAssertTrue(engine.evaluationIssues.isEmpty, engine.evaluationIssues.joined(separator: "\n"))
    }

    func testDefaultFormulaResultsMatchExcelCache() throws {
        let engine = try TestSupport.makeEngine()
        var mismatches: [String] = []
        for sheet in engine.data.sheets {
            for cell in sheet.cells {
                guard cell.formula != nil, let cached = cell.cached else {
                    continue
                }
                if sheet.name == "Planner", cell.address == "Y17" {
                    continue
                }
                let key = "\(sheet.name)!\(cell.address)"
                let actual = engine.value(forKey: key)
                let expected = ExcelValue(cached)
                if !Self.equals(actual, expected) {
                    mismatches.append("\(key): app \(actual.displayText), Excel \(expected.displayText)")
                }
            }
        }
        XCTAssertTrue(mismatches.isEmpty, mismatches.prefix(25).joined(separator: "\n"))
    }

    func testColorMacroHasNativeReplacement() throws {
        let engine = try TestSupport.makeEngine()
        XCTAssertEqual(engine.value(forKey: CellKey.planner("Y17")), .string("#FFFFFF00"))
        let color = BeerColor(engine: engine)
        XCTAssertEqual(color.hex, "#FFFFFF")
        XCTAssertEqual(color.alpha, 0)
    }

    func testChangingVolumeRecalculatesDependentFormulas() throws {
        let engine = try TestSupport.makeEngine()
        engine.set(.number(40), forKey: CellKey.planner("B3"))
        XCTAssertEqual(engine.double(forKey: CellKey.planner("L27")), 40)
    }

    func testFormulaOverrideCanBeReset() throws {
        let engine = try TestSupport.makeEngine()
        let key = CellKey.planner("D36")
        XCTAssertEqual(engine.double(forKey: key), 0)
        engine.set(.number(12), forKey: key)
        XCTAssertEqual(engine.double(forKey: key), 12)
        engine.set(nil, forKey: key)
        XCTAssertEqual(engine.double(forKey: key), 0)
    }

    func testCatalogContainsCompleteWorkbookTables() throws {
        let engine = try TestSupport.makeEngine()
        let catalog = IngredientCatalog(engine: engine)
        XCTAssertEqual(catalog.groups.map { $0.entries.count }, [54, 43, 28, 45, 106, 29])
    }

    private static func equals(_ lhs: ExcelValue, _ rhs: ExcelValue) -> Bool {
        if case .number(let left) = lhs, case .number(let right) = rhs {
            let tolerance = max(1e-7, abs(right) * 1e-9)
            return abs(left - right) <= tolerance
        }
        return lhs == rhs
    }
}
