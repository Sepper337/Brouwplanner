import Foundation

indirect enum ExcelValue: Equatable {
    case empty
    case number(Double)
    case string(String)
    case bool(Bool)
    case error(String)
    case range([[ExcelValue]])

    init(_ stored: StoredValue) {
        switch stored {
        case .empty:
            self = .empty
        case .number(let value):
            self = .number(value)
        case .string(let value):
            self = .string(value)
        case .bool(let value):
            self = .bool(value)
        case .error(let value):
            self = .error(value)
        }
    }

    var storedValue: StoredValue? {
        switch self {
        case .empty:
            return .empty
        case .range:
            return nil
        case .number(let value):
            return .number(value)
        case .string(let value):
            return .string(value)
        case .bool(let value):
            return .bool(value)
        case .error(let value):
            return .error(value)
        }
    }

    var isError: Bool {
        if case .error(_) = self {
            return true
        }
        return false
    }

    var doubleValue: Double? {
        switch self {
        case .empty:
            return 0
        case .number(let value):
            return value.isFinite ? value : nil
        case .bool(let value):
            return value ? 1 : 0
        case .string(let value):
            let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let number = Double(normalized), number.isFinite else {
                return nil
            }
            return number
        case .error(_), .range(_):
            return nil
        }
    }

    var conditionValue: Bool? {
        switch self {
        case .empty:
            return false
        case .number(let value):
            return value.isFinite ? (value != 0) : nil
        case .bool(let value):
            return value
        case .string(let value):
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if let number = Double(trimmed), number.isFinite {
                return number != 0
            }
            switch trimmed.lowercased() {
            case "waar", "true":
                return true
            case "onwaar", "false", "":
                return false
            default:
                return nil
            }
        case .error(_), .range(_):
            return nil
        }
    }

    var textValue: String {
        switch self {
        case .empty:
            return ""
        case .number(let value):
            return Self.formatNumber(value)
        case .string(let value):
            return value
        case .bool(let value):
            return value ? "WAAR" : "ONWAAR"
        case .error(let value):
            return value
        case .range(let rows):
            return rows.first?.first?.textValue ?? ""
        }
    }

    var displayText: String {
        switch self {
        case .error(let value):
            return "Fout \(value)"
        default:
            return textValue
        }
    }

    var flattened: [ExcelValue] {
        switch self {
        case .range(let rows):
            return rows.flatMap { $0 }
        default:
            return [self]
        }
    }

    static func formatNumber(_ value: Double) -> String {
        guard value.isFinite else {
            return "Ongeldig getal"
        }
        if value == 0 {
            return "0"
        }
        return String(format: "%.15g", value)
    }

    static func compare(_ lhs: ExcelValue, _ rhs: ExcelValue) -> ComparisonResult? {
        if case .number(let value) = lhs, !value.isFinite {
            return nil
        }
        if case .number(let value) = rhs, !value.isFinite {
            return nil
        }
        if lhs.isError || rhs.isError {
            return nil
        }
        if case .range(_) = lhs {
            return nil
        }
        if case .range(_) = rhs {
            return nil
        }
        if let leftNumber = lhs.doubleValue, let rightNumber = rhs.doubleValue {
            if leftNumber < rightNumber {
                return .orderedAscending
            }
            if leftNumber > rightNumber {
                return .orderedDescending
            }
            return .orderedSame
        }
        return lhs.textValue.compare(rhs.textValue, options: [.caseInsensitive], locale: Locale(identifier: "nl_NL"))
    }
}
