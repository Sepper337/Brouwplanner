import Foundation

enum StoredValue: Codable, Equatable {
    case empty
    case number(Double)
    case string(String)
    case bool(Bool)
    case error(String)

    var text: String {
        switch self {
        case .empty:
            return ""
        case .number(let value):
            return ExcelValue.formatNumber(value)
        case .string(let value), .error(let value):
            return value
        case .bool(let value):
            return value ? "WAAR" : "ONWAAR"
        }
    }
}
