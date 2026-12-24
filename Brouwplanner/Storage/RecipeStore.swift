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
            try StorageDateCoder.decode(from: decoder)
        }
        return try decoder.decode([Recipe].self, from: data)
    }

    func save(_ recipes: [Recipe]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            try StorageDateCoder.encode(date, to: encoder)
        }
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(recipes)
        try SecureJSONFile.write(data, to: fileURL, maxBytes: Self.maximumBytes)
    }
}
