import Foundation

enum SecureJSONFileError: LocalizedError {
    case fileTooLarge(limit: Int)
    case unsupportedFileType

    var errorDescription: String? {
        switch self {
        case .fileTooLarge(let limit):
            return "Het opslagbestand overschrijdt de limiet van \(limit) bytes."
        case .unsupportedFileType:
            return "Het opslagbestand is geen regulier bestand."
        }
    }
}

enum SecureJSONFile {
    static func read(from url: URL, maxBytes: Int) throws -> Data {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard let type = attributes[.type] as? FileAttributeType, type == .typeRegular else {
            throw SecureJSONFileError.unsupportedFileType
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: maxBytes + 1) ?? Data()
        guard data.count <= maxBytes else {
            throw SecureJSONFileError.fileTooLarge(limit: maxBytes)
        }
        try FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.complete],
            ofItemAtPath: url.path
        )
        return data
    }

    static func write(_ data: Data, to url: URL, maxBytes: Int) throws {
        guard data.count <= maxBytes else {
            throw SecureJSONFileError.fileTooLarge(limit: maxBytes)
        }
        let directory = url.deletingLastPathComponent()
        let protection: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.complete]
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: protection
        )
        if FileManager.default.fileExists(atPath: url.path) {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            guard let type = attributes[.type] as? FileAttributeType, type == .typeRegular else {
                throw SecureJSONFileError.unsupportedFileType
            }
        }
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        try FileManager.default.setAttributes(protection, ofItemAtPath: url.path)
    }
}

enum StorageDateCoder {
    static func encode(_ date: Date, to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        let value = BitPatternDate(
            secondsBitPattern: String(date.timeIntervalSince1970.bitPattern)
        )
        try container.encode(value)
    }

    static func decode(from decoder: Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(BitPatternDate.self) {
            guard let bitPattern = UInt64(value.secondsBitPattern) else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Ongeldige datum-bitpattern"
                )
            }
            let interval = Double(bitPattern: bitPattern)
            guard interval.isFinite else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Niet-eindige datum"
                )
            }
            return Date(timeIntervalSince1970: interval)
        }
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
        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "Ongeldige datum: \(text)"
        )
    }
}

private struct BitPatternDate: Codable {
    let secondsBitPattern: String
}
