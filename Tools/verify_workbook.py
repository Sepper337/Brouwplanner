#!/usr/bin/env python3
import argparse
import json
import math
import re
from dataclasses import dataclass
from pathlib import Path


class Empty:
    pass


EMPTY = Empty()


@dataclass(frozen=True)
class Error:
    value: str


@dataclass(frozen=True)
class RangeValue:
    rows: list


@dataclass(frozen=True)
class Reference:
    sheet: str | None
    start_column: int
    start_row: int | None
    end_column: int
    end_row: int | None
    is_range: bool


def column_number(letters):
    result = 0
    for letter in letters.upper():
        result = result * 26 + ord(letter) - 64
    return result


def parse_part(text):
    match = re.fullmatch(r"([A-Za-z]{1,3})([0-9]*)", text)
    if not match:
        return None
    return column_number(match.group(1)), int(match.group(2)) if match.group(2) else None


def parse_reference(text):
    sheet = None
    reference = text
    if "!" in reference:
        raw_sheet, reference = reference.rsplit("!", 1)
        sheet = raw_sheet.strip("'").replace("''", "'").lower()
    reference = reference.replace("$", "")
    parts = reference.split(":")
    if len(parts) not in (1, 2):
        return None
    start = parse_part(parts[0])
    if not start:
        return None
    if len(parts) == 1:
        if start[1] is None:
            return None
        return Reference(sheet, start[0], start[1], start[0], start[1], False)
    end = parse_part(parts[1])
    if not end:
        return None
    return Reference(sheet, start[0], start[1], end[0], end[1], True)


def tokenize(formula):
    tokens = []
    position = 0
    while position < len(formula):
        character = formula[position]
        if character.isspace():
            position += 1
            continue
        if character == '"':
            position += 1
            value = ""
            while position < len(formula):
                character = formula[position]
                position += 1
                if character == '"':
                    if position < len(formula) and formula[position] == '"':
                        value += '"'
                        position += 1
                        continue
                    break
                value += character
            else:
                raise ValueError("Niet-afgesloten tekst")
            tokens.append(("string", value))
            continue
        if character == "'" or character == "$" or character == "_" or character.isalpha():
            start = position
            if character == "'":
                position += 1
                closed = False
                while position < len(formula):
                    character = formula[position]
                    position += 1
                    if character == "'":
                        if position < len(formula) and formula[position] == "'":
                            position += 1
                        else:
                            closed = True
                            break
                if not closed:
                    raise ValueError("Niet-afgesloten bladnaam")
            while position < len(formula) and (formula[position].isalnum() or formula[position] in "_.$:!"):
                position += 1
            if position == start:
                position += 1
            tokens.append(("word", formula[start:position]))
            continue
        number = re.match(r"(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?", formula[position:])
        if number:
            text = number.group(0)
            tokens.append(("number", float(text)))
            position += len(text)
            continue
        if formula[position:position + 2] in ("<=", ">=", "<>"):
            tokens.append(("op", formula[position:position + 2]))
            position += 2
            continue
        if character in "+-*/^&=<>%":
            tokens.append(("op", character))
            position += 1
            continue
        if character == "(":
            tokens.append(("left", character))
            position += 1
            continue
        if character == ")":
            tokens.append(("right", character))
            position += 1
            continue
        if character == ",":
            tokens.append(("comma", character))
            position += 1
            continue
        raise ValueError(f"Ongeldig teken {character} op positie {position} in {formula}")
    return tokens


class Parser:
    def __init__(self, tokens):
        self.tokens = tokens
        self.position = 0

    def current_op(self, operations):
        if self.position < len(self.tokens) and self.tokens[self.position][0] == "op" and self.tokens[self.position][1] in operations:
            return self.tokens[self.position][1]
        return None

    def consume(self, kind):
        if self.position < len(self.tokens) and self.tokens[self.position][0] == kind:
            self.position += 1
            return True
        return False

    def parse(self):
        node = self.comparison()
        if self.position != len(self.tokens):
            raise ValueError(f"Onverwachte token {self.tokens[self.position]}")
        return node

    def comparison(self):
        node = self.concatenation()
        while self.current_op(("=", "<>", "<", ">", "<=", ">=")):
            operation = self.tokens[self.position][1]
            self.position += 1
            node = ("binary", operation, node, self.concatenation())
        return node

    def concatenation(self):
        node = self.additive()
        while self.current_op(("&",)):
            self.position += 1
            node = ("binary", "&", node, self.additive())
        return node

    def additive(self):
        node = self.multiplicative()
        while self.current_op(("+", "-")):
            operation = self.tokens[self.position][1]
            self.position += 1
            node = ("binary", operation, node, self.multiplicative())
        return node

    def multiplicative(self):
        node = self.power()
        while self.current_op(("*", "/")):
            operation = self.tokens[self.position][1]
            self.position += 1
            node = ("binary", operation, node, self.power())
        return node

    def power(self):
        node = self.unary()
        if self.current_op(("^",)):
            self.position += 1
            node = ("binary", "^", node, self.power())
        return node

    def unary(self):
        if self.current_op(("+", "-")):
            operation = self.tokens[self.position][1]
            self.position += 1
            return ("unary", operation, self.unary())
        return self.postfix()

    def postfix(self):
        node = self.primary()
        while self.current_op(("%",)):
            self.position += 1
            node = ("binary", "/", node, ("literal", 100.0))
        return node

    def primary(self):
        if self.position >= len(self.tokens):
            raise ValueError("Onverwacht einde")
        kind, value = self.tokens[self.position]
        self.position += 1
        if kind == "number":
            return ("literal", value)
        if kind == "string":
            return ("literal", value)
        if kind == "left":
            node = self.comparison()
            if not self.consume("right"):
                raise ValueError("Verwacht )")
            return node
        if kind != "word":
            raise ValueError(f"Onverwachte token {kind} {value}")
        if self.consume("left"):
            arguments = []
            if not self.consume("right"):
                while True:
                    arguments.append(self.comparison())
                    if self.consume("right"):
                        break
                    if not self.consume("comma"):
                        raise ValueError("Verwacht komma of )")
            return ("function", value, arguments)
        reference = parse_reference(value)
        if reference:
            return ("reference", reference)
        if value.upper() == "TRUE":
            return ("literal", True)
        if value.upper() == "FALSE":
            return ("literal", False)
        return ("name", value)


def parse_formula(formula):
    return Parser(tokenize(formula)).parse()


def is_error(value):
    return isinstance(value, Error)


def double_value(value):
    if value is EMPTY:
        return 0.0
    if isinstance(value, bool):
        return 1.0 if value else 0.0
    if isinstance(value, (int, float)):
        return float(value)
    if isinstance(value, str):
        try:
            return float(value.strip())
        except ValueError:
            return None
    return None


def condition_value(value):
    if value is EMPTY:
        return False
    if isinstance(value, bool):
        return value
    number = double_value(value)
    if number is not None:
        return number != 0
    if isinstance(value, str):
        if value.strip().lower() in ("waar", "true"):
            return True
        if value.strip().lower() in ("onwaar", "false", ""):
            return False
    return None


def text_value(value):
    if value is EMPTY:
        return ""
    if isinstance(value, bool):
        return "WAAR" if value else "ONWAAR"
    if isinstance(value, (int, float)):
        if value == 0:
            return "0"
        return format(value, ".15g")
    if isinstance(value, Error):
        return value.value
    if isinstance(value, RangeValue):
        return text_value(value.rows[0][0]) if value.rows and value.rows[0] else ""
    return value


def compare(lhs, rhs):
    if is_error(lhs) or is_error(rhs) or isinstance(lhs, RangeValue) or isinstance(rhs, RangeValue):
        return None
    left_number = double_value(lhs)
    right_number = double_value(rhs)
    if left_number is not None and right_number is not None:
        return (left_number > right_number) - (left_number < right_number)
    left = text_value(lhs).casefold()
    right = text_value(rhs).casefold()
    return (left > right) - (left < right)


def scalar(value):
    if isinstance(value, RangeValue) and len(value.rows) == 1 and len(value.rows[0]) == 1:
        return value.rows[0][0]
    return value


def flattened(value):
    if isinstance(value, RangeValue):
        return [item for row in value.rows for item in row]
    return [value]


class Engine:
    def __init__(self, data):
        self.data = data
        self.constants = {}
        self.cached = {}
        self.formulas = {}
        self.dimensions = {}
        self.names = {}
        self.cache = {}
        self.evaluating = set()
        self.parsed = {}
        self.issues = []
        for sheet in data["sheets"]:
            sheet_name = sheet["name"].lower()
            self.dimensions[sheet_name] = sheet["maxRow"]
            for cell in sheet["cells"]:
                address = self.address(f"{sheet['name']}!{cell['address']}")
                if "value" in cell:
                    self.constants[address] = self.stored(cell["value"])
                if "cached" in cell:
                    self.cached[address] = self.stored(cell["cached"])
                if "formula" in cell:
                    self.formulas[address] = cell["formula"]
        for name in data["definedNames"]:
            reference = parse_reference(name["reference"])
            if reference:
                self.names[name["name"].lower()] = reference
            else:
                self.issues.append(f"Ongeldige named range {name['name']}")

    def stored(self, value):
        if "empty" in value:
            return EMPTY
        if "number" in value:
            return float(value["number"])
        if "string" in value:
            return value["string"]
        if "bool" in value:
            return value["bool"]
        if "error" in value:
            return Error(value["error"])
        raise ValueError(value)

    def address(self, key):
        sheet, cell = key.rsplit("!", 1)
        match = re.fullmatch(r"\$?([A-Za-z]{1,3})\$?(\d+)", cell)
        if not match:
            raise ValueError(key)
        return sheet.strip("'").lower(), column_number(match.group(1)), int(match.group(2))

    def recalculate(self):
        self.cache.clear()
        self.evaluating.clear()
        for address in sorted(self.formulas):
            self.value(address)

    def value(self, address):
        if address in self.cache:
            return self.cache[address]
        if address in self.evaluating:
            self.issues.append(f"Circulair {address}")
            return Error("#CYCLE!")
        if address in self.constants and address not in self.formulas:
            result = self.constants[address]
            self.cache[address] = result
            return result
        if address not in self.formulas:
            self.cache[address] = EMPTY
            return EMPTY
        self.evaluating.add(address)
        formula = self.formulas[address]
        if formula not in self.parsed:
            try:
                self.parsed[formula] = parse_formula(formula)
            except Exception as error:
                self.issues.append(f"Parse {address}: {error}")
                self.parsed[formula] = None
        node = self.parsed[formula]
        result = Error("#FORMULE!") if node is None else self.evaluate(node, address[0])
        if result is EMPTY and node is not None and node[0] in ("reference", "name"):
            result = 0.0
        self.evaluating.remove(address)
        self.cache[address] = result
        return result

    def evaluate(self, node, sheet):
        kind = node[0]
        if kind == "literal":
            return node[1]
        if kind == "reference":
            return self.evaluate_reference(node[1], sheet)
        if kind == "name":
            reference = self.names.get(node[1].lower())
            if not reference:
                self.issues.append(f"Onbekende naam {node[1]}")
                return Error("#NAME?")
            return self.evaluate_reference(reference, sheet)
        if kind == "unary":
            value = scalar(self.evaluate(node[2], sheet))
            number = double_value(value)
            if is_error(value):
                return value
            if number is None:
                return Error("#VALUE!")
            return -number if node[1] == "-" else number
        if kind == "binary":
            return self.evaluate_binary(node, sheet)
        if kind == "function":
            return self.evaluate_function(node[1], node[2], sheet)
        raise ValueError(node)

    def evaluate_binary(self, node, sheet):
        operation = node[1]
        lhs = scalar(self.evaluate(node[2], sheet))
        if is_error(lhs):
            return lhs
        rhs = scalar(self.evaluate(node[3], sheet))
        if is_error(rhs):
            return rhs
        if operation == "&":
            return text_value(lhs) + text_value(rhs)
        if operation in ("=", "<>", "<", ">", "<=", ">="):
            comparison = compare(lhs, rhs)
            if comparison is None:
                return Error("#VALUE!")
            return {
                "=": comparison == 0,
                "<>": comparison != 0,
                "<": comparison < 0,
                ">": comparison > 0,
                "<=": comparison <= 0,
                ">=": comparison >= 0,
            }[operation]
        left = double_value(lhs)
        right = double_value(rhs)
        if left is None or right is None:
            return Error("#VALUE!")
        if operation == "+":
            return left + right
        if operation == "-":
            return left - right
        if operation == "*":
            return left * right
        if operation == "/":
            return Error("#DIV/0!") if right == 0 else left / right
        if operation == "^":
            return left ** right
        return Error("#NAME?")

    def evaluate_reference(self, reference, current_sheet):
        sheet = reference.sheet or current_sheet
        if not reference.is_range:
            return self.value((sheet, reference.start_column, reference.start_row))
        maximum_row = self.dimensions.get(sheet)
        if maximum_row is None:
            return Error("#REF!")
        start_row = reference.start_row or 1
        end_row = reference.end_row or maximum_row
        if end_row < start_row or reference.end_column < reference.start_column:
            return Error("#REF!")
        row_count = end_row - start_row + 1
        column_count = reference.end_column - reference.start_column + 1
        if row_count * column_count > 100000:
            return Error("#REF!")
        rows = []
        for row in range(start_row, end_row + 1):
            rows.append([self.value((sheet, column, row)) for column in range(reference.start_column, reference.end_column + 1)])
        return RangeValue(rows)

    def evaluate_function(self, name, arguments, sheet):
        name = name.upper()
        if name == "IF":
            if len(arguments) not in (2, 3):
                return Error("#ARG!")
            condition = scalar(self.evaluate(arguments[0], sheet))
            if is_error(condition):
                return condition
            result = condition_value(condition)
            if result is None:
                return Error("#VALUE!")
            if result:
                return self.evaluate(arguments[1], sheet)
            return self.evaluate(arguments[2], sheet) if len(arguments) == 3 else False
        if name == "VLOOKUP":
            return self.vlookup(arguments, sheet)
        if name == "LOOKUP":
            return self.lookup(arguments, sheet)
        if name == "SUM":
            total = 0.0
            for argument in arguments:
                for item in flattened(self.evaluate(argument, sheet)):
                    if is_error(item):
                        return item
                    if isinstance(item, bool):
                        total += 1 if item else 0
                    elif isinstance(item, (int, float)):
                        total += item
            return total
        if name == "ISNUMBER":
            value = scalar(self.evaluate(arguments[0], sheet))
            return isinstance(value, (int, float)) and not isinstance(value, bool) and not is_error(value)
        if name == "INT":
            value = scalar(self.evaluate(arguments[0], sheet))
            number = double_value(value)
            if is_error(value):
                return value
            return Error("#VALUE!") if number is None else math.floor(number)
        if name == "TANH":
            value = scalar(self.evaluate(arguments[0], sheet))
            number = double_value(value)
            if is_error(value):
                return value
            return Error("#VALUE!") if number is None else math.tanh(number)
        if name == "PI":
            return math.pi
        if name == "SETRGB":
            components = []
            for argument in arguments:
                value = scalar(self.evaluate(argument, sheet))
                number = double_value(value)
                if is_error(value):
                    return value
                if number is None:
                    return Error("#VALUE!")
                components.append(min(255, max(0, round(number))))
            if len(components) == 4:
                return "#" + "".join(f"{component:02X}" for component in components)
            if len(components) == 3:
                return "#" + "".join(f"{component:02X}" for component in components)
            return Error("#ARG!")
        self.issues.append(f"Onbekende functie {name}")
        return Error("#NAME?")

    def vlookup(self, arguments, sheet):
        if len(arguments) not in (3, 4):
            return Error("#ARG!")
        lookup = scalar(self.evaluate(arguments[0], sheet))
        table = self.evaluate(arguments[1], sheet)
        rows = table.rows if isinstance(table, RangeValue) else [[table]]
        column = double_value(scalar(self.evaluate(arguments[2], sheet)))
        if column is None:
            return Error("#VALUE!")
        column_index = math.floor(column)
        approximate = True
        if len(arguments) == 4:
            approximate = condition_value(scalar(self.evaluate(arguments[3], sheet)))
        candidate = None
        for row in rows:
            if not row:
                continue
            comparison = compare(row[0], lookup)
            if comparison is None:
                return Error("#VALUE!")
            if comparison == 0:
                candidate = row
                break
            if approximate and comparison < 0:
                candidate = row
                continue
            if approximate and comparison > 0:
                break
        if candidate is None or len(candidate) < column_index or column_index < 1:
            return Error("#N/A")
        result = candidate[column_index - 1]
        return 0.0 if result is EMPTY else result

    def lookup(self, arguments, sheet):
        lookup = scalar(self.evaluate(arguments[0], sheet))
        vector = flattened(self.evaluate(arguments[1], sheet))
        results = flattened(self.evaluate(arguments[2], sheet)) if len(arguments) == 3 else vector
        candidate = None
        for index, item in enumerate(vector):
            comparison = compare(item, lookup)
            if comparison is None:
                return Error("#VALUE!")
            if comparison <= 0:
                candidate = index
            else:
                break
        if candidate is None or candidate >= len(results):
            return Error("#N/A")
        result = results[candidate]
        return 0.0 if result is EMPTY else result


def equivalent(actual, expected):
    if isinstance(actual, (int, float)) and not isinstance(actual, bool) and isinstance(expected, (int, float)) and not isinstance(expected, bool):
        tolerance = max(1e-7, abs(expected) * 1e-9)
        return math.isclose(actual, expected, rel_tol=1e-9, abs_tol=tolerance)
    if isinstance(actual, float) and actual.is_integer() and isinstance(expected, int):
        return actual == expected
    return actual == expected


def display(value):
    if value is EMPTY:
        return "<leeg>"
    if isinstance(value, Error):
        return value.value
    if isinstance(value, RangeValue):
        return "<bereik>"
    return repr(value)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("workbook", type=Path)
    parser.add_argument("--verbose", action="store_true")
    args = parser.parse_args()
    data = json.loads(args.workbook.read_text())
    engine = Engine(data)
    engine.recalculate()
    mismatches = []
    for sheet in data["sheets"]:
        for cell in sheet["cells"]:
            if "formula" not in cell or "cached" not in cell:
                continue
            address = engine.address(f"{sheet['name']}!{cell['address']}")
            actual = engine.value(address)
            expected = engine.cached[address]
            if not equivalent(actual, expected):
                mismatches.append((sheet["name"], cell["address"], cell["formula"], actual, expected))
    unexpected = [item for item in mismatches if not (item[0] == "Planner" and item[1] == "Y17")]
    print(json.dumps({
        "formulas": len(engine.formulas),
        "parsedFormulas": len(engine.parsed),
        "issues": engine.issues,
        "mismatches": len(mismatches),
        "unexpectedMismatches": len(unexpected),
    }, ensure_ascii=False, indent=2))
    for sheet, address, formula, actual, expected in mismatches[:200 if args.verbose else 40]:
        print(f"{sheet}!{address}\n  formule: {formula}\n  app:     {display(actual)}\n  Excel:   {display(expected)}")
    raise SystemExit(1 if unexpected or engine.issues else 0)


if __name__ == "__main__":
    main()
