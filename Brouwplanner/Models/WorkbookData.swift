import Foundation

struct WorkbookData: Codable {
    let formatVersion: Int
    let sheets: [WorkbookSheet]
    let definedNames: [DefinedName]
    let comments: [CellComment]
    let validations: [CellValidation]
}

struct WorkbookSheet: Codable {
    let name: String
    let maxRow: Int
    let maxColumn: Int
    let cells: [WorkbookCell]
}

struct WorkbookCell: Codable {
    let address: String
    let value: StoredValue?
    let formula: String?
    let cached: StoredValue?
}

struct DefinedName: Codable {
    let name: String
    let reference: String
}

struct CellComment: Codable, Identifiable {
    let sheet: String
    let address: String
    let text: String

    var id: String {
        "\(sheet)!\(address)"
    }
}

struct CellValidation: Codable {
    let sheet: String
    let cells: String
    let type: String
    let `operator`: String
    let formula1: String
    let formula2: String
    let promptTitle: String
    let prompt: String
    let errorTitle: String
    let error: String
    let allowBlank: Bool
}
