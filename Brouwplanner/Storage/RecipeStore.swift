import Foundation

struct RecipeStore {
    let fileURL: URL
    static let maximumBytes = 25 * 1024 * 1024

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
            return
        }
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent("Brouwplanner", isDirectory: true)
        self.fileURL = (directory ?? FileManager.default.temporaryDirectory)
            .appendingPathComponent("recipes.json")
    }

    func load() throws -> [Recipe] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }
        let data = try SecureJSONFile.read(from: fileURL, maxBytes: Self.maximumBytes)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            try Self.decodeDate(from: decoder)
        }
        return try decoder.decode([Recipe].self, from: data)
    }

    func save(_ recipes: [Recipe]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(recipes)
        try SecureJSONFile.write(data, to: fileURL, maxBytes: Self.maximumBytes)
    }

    private static func decodeDate(from decoder: Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        if let interval = try? container.decode(Double.self), interval.isFinite {
            return Date(timeIntervalSince1970: interval)
        }
        let text = try container.decode(String.self)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: text) {
            return date
        }
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: text) {
            return date
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Ongeldige datum: \(text)")
    }
}
