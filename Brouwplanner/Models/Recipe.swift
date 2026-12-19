import Foundation

struct Recipe: Identifiable, Codable, Equatable {
    let id: UUID
    var createdAt: Date
    var updatedAt: Date
    var cells: [String: StoredValue]

    init(id: UUID = UUID(), date: Date = Date(), cells: [String: StoredValue] = [:]) {
        self.id = id
        self.createdAt = date
        self.updatedAt = date
        self.cells = cells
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
