import Foundation

struct WidgetSnapshot: Codable, Equatable {
    let recipeName: String
    let style: String
    let volume: String
    let beginSG: String
    let bitterness: String
    let color: String
    let updatedAt: Date

    static let empty = WidgetSnapshot(
        recipeName: "Brouwplanner",
        style: "Open de app om een recept te kiezen",
        volume: "—",
        beginSG: "—",
        bitterness: "—",
        color: "—",
        updatedAt: Date(timeIntervalSince1970: 0)
    )
}

struct WidgetSnapshotStore {
    static let appGroup = "group.nl.sepper337.brouwplanner"
    private static let maximumBytes = 64 * 1024
    private let fileURL: URL?

    init() {
        fileURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: Self.appGroup)?
            .appendingPathComponent("widget-snapshot.json")
    }

    init(fileURL: URL?) {
        self.fileURL = fileURL
    }

    func load() -> WidgetSnapshot? {
        guard let fileURL,
              FileManager.default.fileExists(atPath: fileURL.path) else {
            return nil
        }
        do {
            let data = try SecureJSONFile.read(from: fileURL, maxBytes: Self.maximumBytes)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .custom { decoder in
                try StorageDateCoder.decode(from: decoder)
            }
            return try decoder.decode(WidgetSnapshot.self, from: data)
        } catch {
            return nil
        }
    }

    func save(_ snapshot: WidgetSnapshot) throws {
        guard let fileURL else {
            return
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            try StorageDateCoder.encode(date, to: encoder)
        }
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(snapshot)
        try SecureJSONFile.write(data, to: fileURL, maxBytes: Self.maximumBytes)
    }

    func clear() {
        guard let fileURL else {
            return
        }
        try? FileManager.default.removeItem(at: fileURL)
    }
}
