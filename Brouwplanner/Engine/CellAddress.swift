import Foundation

struct CellAddress: Hashable, CustomStringConvertible {
    let sheet: String
    let column: Int
    let row: Int

    init?(sheet: String, column: Int, row: Int) {
        guard column > 0, row > 0 else {
            return nil
        }
        self.sheet = sheet.lowercased()
        self.column = column
        self.row = row
    }

    init?(_ key: String) {
        let parts = key.split(separator: "!", maxSplits: 1, omittingEmptySubsequences: false)
        let sheet: String
        let address: String
        if parts.count == 2 {
            sheet = String(parts[0])
            address = String(parts[1])
        } else {
            sheet = "Planner"
            address = key
        }
        let cleanedSheet = sheet.trimmingCharacters(in: CharacterSet(charactersIn: "'"))
            .replacingOccurrences(of: "''", with: "'")
        let cleanedAddress = address.replacingOccurrences(of: "$", with: "")
        let pattern = #"^([A-Za-z]{1,3})([0-9]+)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: cleanedAddress, range: NSRange(cleanedAddress.startIndex..., in: cleanedAddress)),
              let columnRange = Range(match.range(at: 1), in: cleanedAddress),
              let rowRange = Range(match.range(at: 2), in: cleanedAddress),
              let column = Self.columnNumber(String(cleanedAddress[columnRange])),
              let row = Int(cleanedAddress[rowRange]) else {
            return nil
        }
        self.init(sheet: cleanedSheet, column: column, row: row)
    }

    var description: String {
        "\(sheet)!\(Self.columnLetters(column))\(row)"
    }

    static func columnNumber(_ letters: String) -> Int? {
        var result = 0
        for character in letters.uppercased() {
            guard let ascii = character.asciiValue, ascii >= 65, ascii <= 90 else {
                return nil
            }
            result = result * 26 + Int(ascii - 65) + 1
        }
        return result > 0 ? result : nil
    }

    static func columnLetters(_ number: Int) -> String {
        var value = number
        var result = ""
        while value > 0 {
            let remainder = (value - 1) % 26
            result = String(UnicodeScalar(65 + remainder)!) + result
            value = (value - 1) / 26
        }
        return result
    }
}

struct CellReference {
    let sheet: String?
    let startColumn: Int
    let startRow: Int?
    let endColumn: Int
    let endRow: Int?
    let isRange: Bool

    init?(_ text: String) {
        var reference = text
        var parsedSheet: String?
        if let separator = reference.lastIndex(of: "!") {
            let rawSheet = String(reference[..<separator])
            reference = String(reference[reference.index(after: separator)...])
            var sheet = rawSheet
            if sheet.hasPrefix("'"), sheet.hasSuffix("'") {
                sheet.removeFirst()
                sheet.removeLast()
            }
            parsedSheet = sheet.replacingOccurrences(of: "''", with: "'").lowercased()
        }
        reference = reference.replacingOccurrences(of: "$", with: "")
        let parts = reference.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 1 || parts.count == 2,
              let start = Self.parsePart(String(parts[0])) else {
            return nil
        }
        if parts.count == 1 {
            guard start.row != nil else {
                return nil
            }
            self.sheet = parsedSheet
            self.startColumn = start.column
            self.startRow = start.row
            self.endColumn = start.column
            self.endRow = start.row
            self.isRange = false
            return
        }
        guard let end = Self.parsePart(String(parts[1])) else {
            return nil
        }
        self.sheet = parsedSheet
        self.startColumn = start.column
        self.startRow = start.row
        self.endColumn = end.column
        self.endRow = end.row
        self.isRange = true
    }

    private static func parsePart(_ text: String) -> (column: Int, row: Int?)? {
        let pattern = #"^([A-Za-z]{1,3})([0-9]*)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let columnRange = Range(match.range(at: 1), in: text),
              let rowRange = Range(match.range(at: 2), in: text) else {
            return nil
        }
        let letters = String(text[columnRange])
        guard let column = CellAddress.columnNumber(letters) else {
            return nil
        }
        let rowText = String(text[rowRange])
        return (column, rowText.isEmpty ? nil : Int(rowText))
    }
}

enum CellKey {
    static func planner(_ address: String) -> String {
        "planner!" + address.uppercased()
    }

    static func brewTable(_ address: String) -> String {
        "brouwtabel!" + address.uppercased()
    }

    static func info(_ address: String) -> String {
        "info-tabellen!" + address.uppercased()
    }

    static func values(_ address: String) -> String {
        "waarden!" + address.uppercased()
    }
}
