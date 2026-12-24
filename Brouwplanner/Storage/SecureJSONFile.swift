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
