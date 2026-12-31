import Foundation

struct RecipeStore {
    enum LoadError: Error {
        case invalidFermentationMeasurements
        case invalidBrewDayProgress
        case invalidBrewChecklistProgress
    }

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
        let recipes = try decoder.decode([Recipe].self, from: data)
        guard recipes.allSatisfy({ recipe in
            recipe.fermentationMeasurements.count <= Recipe.maximumFermentationMeasurements &&
            recipe.fermentationMeasurements.allSatisfy(\.isValid)
        }) else {
            throw LoadError.invalidFermentationMeasurements
        }
        guard recipes.allSatisfy({ recipe in
            recipe.completedBrewDayStepIDs.count <= Recipe.maximumBrewDaySteps &&
            recipe.completedBrewDayStepIDs.allSatisfy { !$0.isEmpty }
        }) else {
            throw LoadError.invalidBrewDayProgress
        }
        guard recipes.allSatisfy({ recipe in
            recipe.completedBrewChecklistItemIDs.count <= Recipe.maximumBrewChecklistItems &&
            Set(recipe.completedBrewChecklistItemIDs).count == recipe.completedBrewChecklistItemIDs.count &&
            recipe.completedBrewChecklistItemIDs.allSatisfy { BrewChecklistCatalog.itemIDs.contains($0) }
        }) else {
            throw LoadError.invalidBrewChecklistProgress
        }
        return recipes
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
