import Foundation

enum StoredValue: Codable, Equatable {
    case empty
    case number(Double)
    case string(String)
    case bool(Bool)
    case error(String)

    private enum CodingKeys: String, CodingKey {
        case empty
        case number
        case string
        case bool
        case error
    }

    private enum AssociatedValueKey: String, CodingKey {
        case value = "_0"
    }

    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(),
           let caseName = try? single.decode(String.self) {
            guard caseName == "empty" else {
                throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Onbekend StoredValue-geval: \(caseName)"))
            }
            self = .empty
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        if container.allKeys.contains(.empty) {
            self = .empty
            return
        }
        if let value = try? container.decode(Double.self, forKey: .number), value.isFinite {
            self = .number(value)
            return
        }
        if let value = try? container.decode(String.self, forKey: .string) {
            self = .string(value)
            return
        }
        if let value = try? container.decode(Bool.self, forKey: .bool) {
            self = .bool(value)
            return
        }
        if let value = try? container.decode(String.self, forKey: .error) {
            self = .error(value)
            return
        }
        if let value = Self.associatedValue(Double.self, from: container, forKey: .number) {
            self = .number(value)
            return
        }
        if let value = Self.associatedValue(String.self, from: container, forKey: .string) {
            self = .string(value)
            return
        }
        if let value = Self.associatedValue(Bool.self, from: container, forKey: .bool) {
            self = .bool(value)
            return
        }
        if let value = Self.associatedValue(String.self, from: container, forKey: .error) {
            self = .error(value)
            return
        }
        throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Ongeldige StoredValue"))
    }

    func encode(to encoder: Encoder) throws {
        if case .empty = self {
            var container = encoder.singleValueContainer()
            try container.encode("empty")
            return
        }

        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .empty:
            break
        case .number(let value):
            guard value.isFinite else {
                throw EncodingError.invalidValue(value, .init(codingPath: container.codingPath, debugDescription: "Niet-eindig getal"))
            }
            try container.encode(value, forKey: .number)
        case .string(let value):
            try container.encode(value, forKey: .string)
        case .bool(let value):
            try container.encode(value, forKey: .bool)
        case .error(let value):
            try container.encode(value, forKey: .error)
        }
    }

    private static func associatedValue<T: Decodable>(
        _ type: T.Type,
        from container: KeyedDecodingContainer<CodingKeys>,
        forKey key: CodingKeys
    ) -> T? {
        guard let nested = try? container.nestedContainer(keyedBy: AssociatedValueKey.self, forKey: key) else {
            return nil
        }
        guard let value = try? nested.decode(T.self, forKey: .value) else {
            return nil
        }
        if let number = value as? Double, !number.isFinite {
            return nil
        }
        return value
    }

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
