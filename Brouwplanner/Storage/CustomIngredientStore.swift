import Foundation

struct CustomIngredientStore {
    let fileURL: URL
    static let maximumBytes = 2 * 1024 * 1024

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
            return
        }
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent("Brouwplanner", isDirectory: true)
        self.fileURL = (directory ?? FileManager.default.temporaryDirectory)
            .appendingPathComponent("custom-ingredients.json")
    }

    func load() throws -> [CustomIngredient] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }
        let data = try SecureJSONFile.read(from: fileURL, maxBytes: Self.maximumBytes)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            try StorageDateCoder.decode(from: decoder)
        }
        return try decoder.decode([CustomIngredient].self, from: data)
    }

    func save(_ ingredients: [CustomIngredient]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            try StorageDateCoder.encode(date, to: encoder)
        }
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(ingredients)
        try SecureJSONFile.write(data, to: fileURL, maxBytes: Self.maximumBytes)
    }
}
