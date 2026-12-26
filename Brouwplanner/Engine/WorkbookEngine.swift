import Foundation

final class WorkbookEngine {
    let data: WorkbookData
    private(set) var loadIssues: [String] = []
    private(set) var evaluationIssues: [String] = []

    private var constants: [CellAddress: ExcelValue] = [:]
    private var cachedValues: [CellAddress: ExcelValue] = [:]
    private var formulas: [CellAddress: String] = [:]
    private var dimensions: [String: (maxRow: Int, maxColumn: Int)] = [:]
    private var definedNames: [String: CellReference] = [:]
    private var overrides: [CellAddress: ExcelValue] = [:]
    private var cache: [CellAddress: ExcelValue] = [:]
    private var evaluating: Set<CellAddress> = []
    private var parsedFormulas: [String: FormulaNode] = [:]

    var formulaCount: Int {
        formulas.count
    }

    var cellCount: Int {
        constants.count + formulas.count
    }

    init(data: WorkbookData) {
        self.data = data
        for sheet in data.sheets {
            let sheetName = sheet.name.lowercased()
            dimensions[sheetName] = (sheet.maxRow, sheet.maxColumn)
            for cell in sheet.cells {
                guard let address = CellAddress("\(sheet.name)!\(cell.address)") else {
                    loadIssues.append("Ongeldig celadres: \(sheet.name)!\(cell.address)")
                    continue
                }
                if let value = cell.value {
                    constants[address] = ExcelValue(value)
                }
                if let cached = cell.cached {
                    cachedValues[address] = ExcelValue(cached)
                }
                if let formula = cell.formula {
                    formulas[address] = formula
                }
            }
        }
        for definedName in data.definedNames {
            guard let reference = CellReference(definedName.reference) else {
                loadIssues.append("Ongeldige named range: \(definedName.name)")
                continue
            }
            definedNames[definedName.name.lowercased()] = reference
        }
        recalculate()
    }

    convenience init(bundle: Bundle = .main) throws {
        guard let url = bundle.url(forResource: "workbook", withExtension: "json") else {
            throw WorkbookEngineError.missingResource
        }
        let data = try Data(contentsOf: url)
        let workbook = try JSONDecoder().decode(WorkbookData.self, from: data)
        self.init(data: workbook)
    }

    func reset(with values: [String: StoredValue] = [:]) {
        overrides.removeAll()
        for (key, value) in values {
            guard let address = CellAddress(key) else {
                recordIssue("Ongeldig receptceladres: \(key)", loading: false)
                continue
            }
            overrides[address] = ExcelValue(value)
        }
        recalculate()
    }

    func set(_ value: StoredValue?, for address: CellAddress) {
        if let value {
            overrides[address] = ExcelValue(value)
        } else {
            overrides.removeValue(forKey: address)
        }
        recalculate()
    }

    func set(_ value: StoredValue?, forKey key: String) {
        guard let address = CellAddress(key) else {
            recordIssue("Ongeldig celadres: \(key)", loading: false)
            return
        }
        set(value, for: address)
    }

    func value(for address: CellAddress) -> ExcelValue {
        if let cached = cache[address] {
            return cached
        }
        if evaluating.contains(address) {
            recordIssue("Circulaire verwijzing: \(address.description)", loading: false)
            return .error("#CYCLE!")
        }
        if let override = overrides[address] {
            cache[address] = override
            return override
        }
        if let formula = formulas[address] {
            evaluating.insert(address)
            let result = evaluateFormula(formula, currentSheet: address.sheet)
            evaluating.remove(address)
            cache[address] = result
            return result
        }
        let result = constants[address] ?? .empty
        cache[address] = result
        return result
    }

    func value(forKey key: String) -> ExcelValue {
        guard let address = CellAddress(key) else {
            return .error("#REF!")
        }
        return value(for: address)
    }

    func cachedValue(forKey key: String) -> ExcelValue? {
        guard let address = CellAddress(key) else {
            return nil
        }
        return cachedValues[address]
    }

    func displayString(forKey key: String) -> String {
        value(forKey: key).displayText
    }

    func double(forKey key: String) -> Double? {
        value(forKey: key).doubleValue
    }

    func recalculate() {
        cache.removeAll()
        evaluating.removeAll()
        evaluationIssues.removeAll()
        for address in formulas.keys.sorted(by: { $0.description < $1.description }) {
            _ = value(for: address)
        }
    }

    private func evaluateFormula(_ formula: String, currentSheet: String) -> ExcelValue {
        let node: FormulaNode
        if let parsed = parsedFormulas[formula] {
            node = parsed
        } else {
            do {
                node = try FormulaParser.parse(formula)
                parsedFormulas[formula] = node
            } catch {
                recordIssue("Formule kan niet worden gelezen: \(formula) — \(error)", loading: false)
                return .error("#FORMULE!")
            }
        }
        let result = evaluate(node, currentSheet: currentSheet)
        if result == .empty {
            switch node {
            case .reference(let reference) where !reference.isRange:
                return .number(0)
            case .name(_):
                return .number(0)
            default:
                break
            }
        }
        return result
    }

    private func evaluate(_ node: FormulaNode, currentSheet: String) -> ExcelValue {
        switch node {
        case .literal(let value):
            return value
        case .reference(let reference):
            return evaluate(reference, currentSheet: currentSheet)
        case .name(let name):
            guard let reference = definedNames[name.lowercased()] else {
                recordIssue("Onbekende named range: \(name)", loading: false)
                return .error("#NAME?")
            }
            return evaluate(reference, currentSheet: currentSheet)
        case .unary(let operation, let child):
            let value = scalar(evaluate(child, currentSheet: currentSheet))
            if value.isError {
                return value
            }
            guard let number = value.doubleValue else {
                return .error("#VALUE!")
            }
            return .number(operation == "-" ? -number : number)
        case .binary(let operation, let lhsNode, let rhsNode):
            return evaluateBinary(operation, lhsNode, rhsNode, currentSheet: currentSheet)
        case .function(let name, let arguments):
            return evaluateFunction(name, arguments: arguments, currentSheet: currentSheet)
        }
    }

    private func evaluateBinary(_ operation: String, _ lhsNode: FormulaNode, _ rhsNode: FormulaNode, currentSheet: String) -> ExcelValue {
        let lhs = scalar(evaluate(lhsNode, currentSheet: currentSheet))
        if lhs.isError {
            return lhs
        }
        let rhs = scalar(evaluate(rhsNode, currentSheet: currentSheet))
        if rhs.isError {
            return rhs
        }
        if operation == "&" {
            return .string(lhs.textValue + rhs.textValue)
        }
        if ["=", "<>", "<", ">", "<=", ">="].contains(operation) {
            guard let comparison = ExcelValue.compare(lhs, rhs) else {
                return .error("#VALUE!")
            }
            switch operation {
            case "=":
                return .bool(comparison == .orderedSame)
            case "<>":
                return .bool(comparison != .orderedSame)
            case "<":
                return .bool(comparison == .orderedAscending)
            case ">":
                return .bool(comparison == .orderedDescending)
            case "<=":
                return .bool(comparison != .orderedDescending)
            default:
                return .bool(comparison != .orderedAscending)
            }
        }
        guard let leftNumber = lhs.doubleValue, let rightNumber = rhs.doubleValue else {
            return .error("#VALUE!")
        }
        switch operation {
        case "+":
            return .number(leftNumber + rightNumber)
        case "-":
            return .number(leftNumber - rightNumber)
        case "*":
            return .number(leftNumber * rightNumber)
        case "/":
            guard rightNumber != 0 else {
                return .error("#DIV/0!")
            }
            return .number(leftNumber / rightNumber)
        case "^":
            return .number(pow(leftNumber, rightNumber))
        default:
            return .error("#NAME?")
        }
    }

    private func evaluate(_ reference: CellReference, currentSheet: String) -> ExcelValue {
        let sheet = reference.sheet ?? currentSheet
        if !reference.isRange {
            guard let row = reference.startRow,
                  let address = CellAddress(sheet: sheet, column: reference.startColumn, row: row) else {
                return .error("#REF!")
            }
            return value(for: address)
        }
        guard let maximumRow = dimensions[sheet]?.maxRow else {
            return .error("#REF!")
        }
        let startRow = reference.startRow ?? 1
        let endRow = reference.endRow ?? maximumRow
        let startColumn = reference.startColumn
        let endColumn = reference.endColumn
        guard startRow > 0, endRow >= startRow, endColumn >= startColumn else {
            return .error("#REF!")
        }
        let rowCount = endRow - startRow + 1
        let columnCount = endColumn - startColumn + 1
        guard rowCount * columnCount <= 100_000 else {
            return .error("#REF!")
        }
        var rows: [[ExcelValue]] = []
        rows.reserveCapacity(rowCount)
        for row in startRow...endRow {
            var values: [ExcelValue] = []
            values.reserveCapacity(columnCount)
            for column in startColumn...endColumn {
                guard let address = CellAddress(sheet: sheet, column: column, row: row) else {
                    return .error("#REF!")
                }
                values.append(value(for: address))
            }
            rows.append(values)
        }
        return .range(rows)
    }

    private func evaluateFunction(_ name: String, arguments: [FormulaNode], currentSheet: String) -> ExcelValue {
        switch name.uppercased() {
        case "IF":
            guard arguments.count == 2 || arguments.count == 3 else {
                return .error("#ARG!")
            }
            let condition = scalar(evaluate(arguments[0], currentSheet: currentSheet))
            if condition.isError {
                return condition
            }
            guard let result = condition.conditionValue else {
                return .error("#VALUE!")
            }
            if result {
                return evaluate(arguments[1], currentSheet: currentSheet)
            }
            if arguments.count == 3 {
                return evaluate(arguments[2], currentSheet: currentSheet)
            }
            return .bool(false)
        case "VLOOKUP":
            return evaluateVLookup(arguments, currentSheet: currentSheet)
        case "LOOKUP":
            return evaluateLookup(arguments, currentSheet: currentSheet)
        case "SUM":
            var total = 0.0
            for argument in arguments {
                let value = evaluate(argument, currentSheet: currentSheet)
                for item in value.flattened {
                    if item.isError {
                        return item
                    }
                    if case .number(let number) = item {
                        total += number
                    } else if case .bool(let bool) = item {
                        total += bool ? 1 : 0
                    }
                }
            }
            return .number(total)
        case "ISNUMBER":
            guard arguments.count == 1 else {
                return .error("#ARG!")
            }
            let value = scalar(evaluate(arguments[0], currentSheet: currentSheet))
            if value.isError {
                return .bool(false)
            }
            if case .number(_) = value {
                return .bool(true)
            }
            return .bool(false)
        case "INT":
            guard arguments.count == 1 else {
                return .error("#ARG!")
            }
            let value = scalar(evaluate(arguments[0], currentSheet: currentSheet))
            if value.isError {
                return value
            }
            guard let number = value.doubleValue else {
                return .error("#VALUE!")
            }
            return .number(number.rounded(.down))
        case "TANH":
            guard arguments.count == 1 else {
                return .error("#ARG!")
            }
            let value = scalar(evaluate(arguments[0], currentSheet: currentSheet))
            if value.isError {
                return value
            }
            guard let number = value.doubleValue else {
                return .error("#VALUE!")
            }
            return .number(tanh(number))
        case "PI":
            guard arguments.isEmpty else {
                return .error("#ARG!")
            }
            return .number(Double.pi)
        case "SETRGB":
            guard arguments.count == 3 || arguments.count == 4 else {
                return .error("#ARG!")
            }
            var components: [Int] = []
            for argument in arguments {
                let value = scalar(evaluate(argument, currentSheet: currentSheet))
                if value.isError {
                    return value
                }
                guard let number = value.doubleValue else {
                    return .error("#VALUE!")
                }
                let clamped = min(255, max(0, number.rounded()))
                components.append(Int(clamped))
            }
            if components.count == 4 {
                return .string(String(format: "#%02X%02X%02X%02X", components[0], components[1], components[2], components[3]))
            }
            return .string(String(format: "#%02X%02X%02X", components[0], components[1], components[2]))
        default:
            recordIssue("Onbekende functie: \(name)", loading: false)
            return .error("#NAME?")
        }
    }

    private func evaluateVLookup(_ arguments: [FormulaNode], currentSheet: String) -> ExcelValue {
        guard arguments.count == 3 || arguments.count == 4 else {
            return .error("#ARG!")
        }
        let lookup = scalar(evaluate(arguments[0], currentSheet: currentSheet))
        if lookup.isError {
            return lookup
        }
        let table = evaluate(arguments[1], currentSheet: currentSheet)
        guard let rows = rows(for: table), !rows.isEmpty else {
            return .error("#VALUE!")
        }
        let columnValue = scalar(evaluate(arguments[2], currentSheet: currentSheet))
        guard let columnNumber = columnValue.doubleValue else {
            return .error("#VALUE!")
        }
        guard columnNumber.isFinite, columnNumber > 0, columnNumber < Double(Int.max) else {
            return .error("#VALUE!")
        }
        let columnIndex = Int(columnNumber.rounded(.down))
        guard columnIndex > 0 else {
            return .error("#VALUE!")
        }
        var approximate = true
        if arguments.count == 4 {
            let flag = scalar(evaluate(arguments[3], currentSheet: currentSheet))
            if flag.isError {
                return flag
            }
            guard let condition = flag.conditionValue else {
                return .error("#VALUE!")
            }
            approximate = condition
        }
        var candidate: [ExcelValue]?
        for row in rows {
            guard let first = row.first else {
                continue
            }
            if first.isError {
                return first
            }
            guard let comparison = ExcelValue.compare(first, lookup) else {
                return .error("#VALUE!")
            }
            if comparison == .orderedSame {
                candidate = row
                break
            }
            if approximate, comparison == .orderedAscending {
                candidate = row
                continue
            }
            if approximate, comparison == .orderedDescending {
                break
            }
        }
        guard let resultRow = candidate, resultRow.count >= columnIndex else {
            return .error("#N/A")
        }
        let result = resultRow[columnIndex - 1]
        return result == .empty ? .number(0) : result
    }

    private func evaluateLookup(_ arguments: [FormulaNode], currentSheet: String) -> ExcelValue {
        guard arguments.count == 2 || arguments.count == 3 else {
            return .error("#ARG!")
        }
        let lookup = scalar(evaluate(arguments[0], currentSheet: currentSheet))
        if lookup.isError {
            return lookup
        }
        let vector = evaluate(arguments[1], currentSheet: currentSheet).flattened
        let results = arguments.count == 3 ? evaluate(arguments[2], currentSheet: currentSheet).flattened : vector
        guard !vector.isEmpty, !results.isEmpty else {
            return .error("#N/A")
        }
        var candidate: Int?
        for index in vector.indices {
            let item = vector[index]
            if item.isError {
                return item
            }
            guard let comparison = ExcelValue.compare(item, lookup) else {
                return .error("#VALUE!")
            }
            if comparison == .orderedSame || comparison == .orderedAscending {
                candidate = index
            } else {
                break
            }
        }
        guard let index = candidate, results.indices.contains(index) else {
            return .error("#N/A")
        }
        let result = results[index]
        return result == .empty ? .number(0) : result
    }

    private func rows(for value: ExcelValue) -> [[ExcelValue]]? {
        switch value {
        case .range(let rows):
            return rows
        case .error(_):
            return nil
        default:
            return [[value]]
        }
    }

    private func scalar(_ value: ExcelValue) -> ExcelValue {
        if case .range(let rows) = value, rows.count == 1, rows[0].count == 1 {
            return rows[0][0]
        }
        return value
    }

    private func recordIssue(_ issue: String, loading: Bool) {
        if loading {
            if !loadIssues.contains(issue) {
                loadIssues.append(issue)
            }
        } else if !evaluationIssues.contains(issue) {
            evaluationIssues.append(issue)
        }
    }
}

enum WorkbookEngineError: Error {
    case missingResource
}
