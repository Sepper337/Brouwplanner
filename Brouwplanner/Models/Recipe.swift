import Foundation

struct FermentationMeasurement: Identifiable, Codable, Equatable {
    let id: UUID
    var date: Date
    var specificGravity: Double
    var temperature: Double?

    init(
        id: UUID = UUID(),
        date: Date,
        specificGravity: Double,
        temperature: Double? = nil
    ) {
        self.id = id
        self.date = date
        self.specificGravity = specificGravity
        self.temperature = temperature
    }

    var isValid: Bool {
        guard date.timeIntervalSince1970.isFinite,
              specificGravity.isFinite,
              (0.5...2.0).contains(specificGravity) else {
            return false
        }
        guard let temperature else {
            return true
        }
        return temperature.isFinite && (-20...80).contains(temperature)
    }
}

struct Recipe: Identifiable, Codable, Equatable {
    static let maximumFermentationMeasurements = 500
    static let maximumBrewDaySteps = 32
    static let maximumBrewChecklistItems = 64

    let id: UUID
    var createdAt: Date
    var updatedAt: Date
    var cells: [String: StoredValue]
    var fermentationMeasurements: [FermentationMeasurement]
    var completedBrewDayStepIDs: [String]
    var completedBrewChecklistItemIDs: [String]

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        cells: [String: StoredValue] = [:],
        fermentationMeasurements: [FermentationMeasurement] = [],
        completedBrewDayStepIDs: [String] = [],
        completedBrewChecklistItemIDs: [String] = []
    ) {
        self.id = id
        self.createdAt = date
        self.updatedAt = date
        self.cells = cells
        self.fermentationMeasurements = fermentationMeasurements
        self.completedBrewDayStepIDs = completedBrewDayStepIDs
        self.completedBrewChecklistItemIDs = completedBrewChecklistItemIDs
    }

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt
        case updatedAt
        case cells
        case fermentationMeasurements
        case completedBrewDayStepIDs
        case completedBrewChecklistItemIDs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        cells = try container.decode([String: StoredValue].self, forKey: .cells)
        fermentationMeasurements = try container.decodeIfPresent(
            [FermentationMeasurement].self,
            forKey: .fermentationMeasurements
        ) ?? []
        completedBrewDayStepIDs = try container.decodeIfPresent([String].self, forKey: .completedBrewDayStepIDs) ?? []
        completedBrewChecklistItemIDs = try container.decodeIfPresent([String].self, forKey: .completedBrewChecklistItemIDs) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encode(cells, forKey: .cells)
        try container.encode(fermentationMeasurements, forKey: .fermentationMeasurements)
        try container.encode(completedBrewDayStepIDs, forKey: .completedBrewDayStepIDs)
        try container.encode(completedBrewChecklistItemIDs, forKey: .completedBrewChecklistItemIDs)
    }

    var name: String {
        let value = cells[CellKey.planner("A1")]?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? "Naamloos brouwsel" : value
    }

    mutating func set(_ value: StoredValue?, forKey key: String) {
        if let value {
            cells[key] = value
        } else {
            cells.removeValue(forKey: key)
        }
        updatedAt = Date()
    }
}
