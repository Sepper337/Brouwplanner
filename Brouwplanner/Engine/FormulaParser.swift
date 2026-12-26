import Foundation

indirect enum FormulaNode {
    case literal(ExcelValue)
    case reference(CellReference)
    case name(String)
    case unary(String, FormulaNode)
    case binary(String, FormulaNode, FormulaNode)
    case function(String, [FormulaNode])
}

enum FormulaParseError: Error, CustomStringConvertible {
    case invalidCharacter(Character)
    case invalidNumber(String)
    case unexpectedToken(String)
    case unterminatedString
    case unterminatedSheet

    var description: String {
        switch self {
        case .invalidCharacter(let character):
            return "Ongeldig teken: \(character)"
        case .invalidNumber(let value):
            return "Ongeldig getal: \(value)"
        case .unexpectedToken(let token):
            return "Onverwachte token: \(token)"
        case .unterminatedString:
            return "Niet-afgesloten tekst"
        case .unterminatedSheet:
            return "Niet-afgesloten bladnaam"
        }
    }
}

private enum FormulaToken: Equatable {
    case number(Double)
    case string(String)
    case word(String)
    case operation(String)
    case leftParenthesis
    case rightParenthesis
    case comma
}

private struct FormulaLexer {
    private let characters: [Character]
    private var position = 0

    init(_ formula: String) {
        characters = Array(formula)
    }

    mutating func tokenize() throws -> [FormulaToken] {
        var tokens: [FormulaToken] = []
        while position < characters.count {
            let character = characters[position]
            if character.isWhitespace {
                position += 1
                continue
            }
            if character == "\"" {
                tokens.append(.string(try readString()))
                continue
            }
            if character == "'" || character == "$" || character == "_" || character.isLetter {
                tokens.append(.word(try readWord()))
                continue
            }
            if character.isNumber || (character == "." && peek()?.isNumber == true) {
                tokens.append(.number(try readNumber()))
                continue
            }
            switch character {
            case "(":
                position += 1
                tokens.append(.leftParenthesis)
            case ")":
                position += 1
                tokens.append(.rightParenthesis)
            case ",":
                position += 1
                tokens.append(.comma)
            case "<", ">":
                position += 1
                if position < characters.count, characters[position] == "=" || (character == "<" && characters[position] == ">") {
                    let operation = String(character) + String(characters[position])
                    position += 1
                    tokens.append(.operation(operation))
                } else {
                    tokens.append(.operation(String(character)))
                }
            case "+", "-", "*", "/", "^", "&", "=", "%":
                position += 1
                tokens.append(.operation(String(character)))
            default:
                throw FormulaParseError.invalidCharacter(character)
            }
        }
        return tokens
    }

    private func peek() -> Character? {
        guard position + 1 < characters.count else {
            return nil
        }
        return characters[position + 1]
    }

    private mutating func readString() throws -> String {
        position += 1
        var result = ""
        while position < characters.count {
            let character = characters[position]
            position += 1
            if character == "\"" {
                if position < characters.count, characters[position] == "\"" {
                    result.append("\"")
                    position += 1
                    continue
                }
                return result
            }
            result.append(character)
        }
        throw FormulaParseError.unterminatedString
    }

    private mutating func readWord() throws -> String {
        var result = ""
        if characters[position] == "'" {
            result.append(characters[position])
            position += 1
            var closed = false
            while position < characters.count {
                let character = characters[position]
                result.append(character)
                position += 1
                if character == "'" {
                    if position < characters.count, characters[position] == "'" {
                        result.append(characters[position])
                        position += 1
                    } else {
                        closed = true
                        break
                    }
                }
            }
            guard closed else {
                throw FormulaParseError.unterminatedSheet
            }
        }
        while position < characters.count {
            let character = characters[position]
            if character.isLetter || character.isNumber || character == "_" || character == "." || character == "$" || character == ":" || character == "!" {
                result.append(character)
                position += 1
            } else {
                break
            }
        }
        if result.isEmpty {
            result.append(characters[position])
            position += 1
        }
        return result
    }

    private mutating func readNumber() throws -> Double {
        let start = position
        var sawExponent = false
        while position < characters.count {
            let character = characters[position]
            if character.isNumber || character == "." {
                position += 1
                continue
            }
            if character == "e" || character == "E" {
                if sawExponent {
                    break
                }
                sawExponent = true
                position += 1
                if position < characters.count, characters[position] == "+" || characters[position] == "-" {
                    position += 1
                }
                continue
            }
            break
        }
        let text = String(characters[start..<position])
        guard let value = Double(text), value.isFinite else {
            throw FormulaParseError.invalidNumber(text)
        }
        return value
    }
}

private struct Parser {
    private let tokens: [FormulaToken]
    private var position = 0

    init(tokens: [FormulaToken]) {
        self.tokens = tokens
    }

    mutating func parse() throws -> FormulaNode {
        let node = try parseComparison()
        guard position == tokens.count else {
            throw FormulaParseError.unexpectedToken(String(describing: tokens[position]))
        }
        return node
    }

    private mutating func parseComparison() throws -> FormulaNode {
        var node = try parseConcatenation()
        while let operation = currentOperation(["=", "<>", "<", ">", "<=", ">="]) {
            position += 1
            node = .binary(operation, node, try parseConcatenation())
        }
        return node
    }

    private mutating func parseConcatenation() throws -> FormulaNode {
        var node = try parseAdditive()
        while currentOperation(["&"]) != nil {
            position += 1
            node = .binary("&", node, try parseAdditive())
        }
        return node
    }

    private mutating func parseAdditive() throws -> FormulaNode {
        var node = try parseMultiplicative()
        while let operation = currentOperation(["+", "-"]) {
            position += 1
            node = .binary(operation, node, try parseMultiplicative())
        }
        return node
    }

    private mutating func parseMultiplicative() throws -> FormulaNode {
        var node = try parsePower()
        while let operation = currentOperation(["*", "/"]) {
            position += 1
            node = .binary(operation, node, try parsePower())
        }
        return node
    }

    private mutating func parsePower() throws -> FormulaNode {
        var node = try parseUnary()
        if currentOperation(["^"]) != nil {
            position += 1
            node = .binary("^", node, try parsePower())
        }
        return node
    }

    private mutating func parseUnary() throws -> FormulaNode {
        if let operation = currentOperation(["+", "-"]) {
            position += 1
            return .unary(operation, try parseUnary())
        }
        return try parsePostfix()
    }

    private mutating func parsePostfix() throws -> FormulaNode {
        var node = try parsePrimary()
        while currentOperation(["%"]) != nil {
            position += 1
            node = .binary("/", node, .literal(.number(100)))
        }
        return node
    }

    private mutating func parsePrimary() throws -> FormulaNode {
        guard position < tokens.count else {
            throw FormulaParseError.unexpectedToken("einde")
        }
        let token = tokens[position]
        position += 1
        switch token {
        case .number(let value):
            return .literal(.number(value))
        case .string(let value):
            return .literal(.string(value))
        case .word(let word):
            if consume(.leftParenthesis) {
                var arguments: [FormulaNode] = []
                if !consume(.rightParenthesis) {
                    while true {
                        arguments.append(try parseComparison())
                        if consume(.rightParenthesis) {
                            break
                        }
                        guard consume(.comma) else {
                            let token = position < tokens.count ? String(describing: tokens[position]) : "einde"
                            throw FormulaParseError.unexpectedToken(token)
                        }
                    }
                }
                return .function(word, arguments)
            }
            if let reference = CellReference(word) {
                return .reference(reference)
            }
            if word.uppercased() == "TRUE" {
                return .literal(.bool(true))
            }
            if word.uppercased() == "FALSE" {
                return .literal(.bool(false))
            }
            return .name(word)
        case .leftParenthesis:
            let node = try parseComparison()
            guard consume(.rightParenthesis) else {
                throw FormulaParseError.unexpectedToken("verwacht )")
            }
            return node
        default:
            throw FormulaParseError.unexpectedToken(String(describing: token))
        }
    }

    private func currentOperation(_ operations: [String]) -> String? {
        guard position < tokens.count else {
            return nil
        }
        if case .operation(let operation) = tokens[position], operations.contains(operation) {
            return operation
        }
        return nil
    }

    private mutating func consume(_ token: FormulaToken) -> Bool {
        guard position < tokens.count, tokens[position] == token else {
            return false
        }
        position += 1
        return true
    }
}

enum FormulaParser {
    static func parse(_ formula: String) throws -> FormulaNode {
        var lexer = FormulaLexer(formula)
        let tokens = try lexer.tokenize()
        var parser = Parser(tokens: tokens)
        return try parser.parse()
    }
}
