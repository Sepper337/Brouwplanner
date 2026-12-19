import XCTest
@testable import Brouwplanner

final class FormulaParserTests: XCTestCase {
    func testEveryExportedFormulaParses() throws {
        let workbook = try TestSupport.loadWorkbook()
        var failures: [String] = []
        for sheet in workbook.sheets {
            for cell in sheet.cells {
                guard let formula = cell.formula else {
                    continue
                }
                do {
                    _ = try FormulaParser.parse(formula)
                } catch {
                    failures.append("\(sheet.name)!\(cell.address): \(error)")
                }
            }
        }
        XCTAssertTrue(failures.isEmpty, failures.joined(separator: "\n"))
    }

    func testArithmeticLookupAndBlankSemantics() {
        let infoCells = [
            cell("A1", value: .string("Pilsmout")),
            cell("B1", value: .number(80)),
            cell("A2", value: .string("Munich")),
            cell("B2", value: .number(85)),
            cell("D1", value: .string("leeg")),
        ]
        let plannerCells = [
            cell("A1", value: .number(2)),
            cell("A2", value: .number(3)),
            cell("A3", formula: "A1+A2*2"),
            cell("A4", formula: "IF(A1=2,\"ja\",\"nee\")"),
            cell("A5", formula: "SUM(A1:A2)"),
            cell("A6", formula: "VLOOKUP(\"Munich\",'Info-Tabellen'!$A:$B,2,0)"),
            cell("A7", formula: "VLOOKUP(\"leeg\",'Info-Tabellen'!$D:$E,2,0)"),
            cell("A8", formula: "Z99"),
            cell("A9", formula: "IF(Z99=\"\",\"leeg\",\"niet leeg\")"),
        ]
        let workbook = WorkbookData(
            formatVersion: 1,
            sheets: [
                WorkbookSheet(name: "Info-Tabellen", maxRow: 2, maxColumn: 5, cells: infoCells),
                WorkbookSheet(name: "Planner", maxRow: 9, maxColumn: 1, cells: plannerCells),
            ],
            definedNames: [],
            comments: [],
            validations: []
        )
        let engine = WorkbookEngine(data: workbook)
        XCTAssertEqual(engine.double(forKey: "planner!A3"), 8)
        XCTAssertEqual(engine.value(forKey: "planner!A4"), .string("ja"))
        XCTAssertEqual(engine.double(forKey: "planner!A5"), 5)
        XCTAssertEqual(engine.double(forKey: "planner!A6"), 85)
        XCTAssertEqual(engine.double(forKey: "planner!A7"), 0)
        XCTAssertEqual(engine.double(forKey: "planner!A8"), 0)
        XCTAssertEqual(engine.value(forKey: "planner!A9"), .string("leeg"))
    }

    private func cell(_ address: String, value: StoredValue? = nil, formula: String? = nil) -> WorkbookCell {
        WorkbookCell(address: address, value: value, formula: formula, cached: nil)
    }
}
