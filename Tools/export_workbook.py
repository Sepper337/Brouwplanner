#!/usr/bin/env python3
import argparse
import json
import posixpath
import re
import xml.etree.ElementTree as ET
from collections import Counter
from pathlib import Path
from zipfile import ZipFile

MAIN = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
OFFICE_REL = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
PACKAGE_REL = "http://schemas.openxmlformats.org/package/2006/relationships"
NS = {"m": MAIN, "r": OFFICE_REL, "p": PACKAGE_REL}


def qualified(namespace, tag):
    return f"{{{namespace}}}{tag}"


def column_number(letters):
    result = 0
    for letter in letters:
        result = result * 26 + ord(letter.upper()) - 64
    return result


def split_address(address):
    match = re.fullmatch(r"\$?([A-Z]+)\$?(\d+)", address)
    if not match:
        raise ValueError(f"Ongeldig celadres: {address}")
    return column_number(match.group(1)), int(match.group(2))


def column_letters(number):
    result = ""
    while number:
        number, remainder = divmod(number - 1, 26)
        result = chr(65 + remainder) + result
    return result


def translate_formula(formula, origin, destination):
    origin_column, origin_row = split_address(origin)
    destination_column, destination_row = split_address(destination)
    column_offset = destination_column - origin_column
    row_offset = destination_row - origin_row
    if column_offset == 0 and row_offset == 0:
        return formula
    reference = re.compile(r"(?<![A-Za-z0-9_])(\$?)([A-Z]{1,3})(\$?)(\d+)(?![A-Za-z0-9_])")

    def replace(match):
        absolute_column, letters, absolute_row, row = match.groups()
        column = column_number(letters)
        if not absolute_column:
            column += column_offset
        translated_row = int(row) if absolute_row else int(row) + row_offset
        if column < 1 or translated_row < 1:
            raise ValueError(f"Formule valt buiten het werkblad: {formula}")
        return f"{absolute_column}{column_letters(column)}{absolute_row}{translated_row}"

    parts = re.split(r'("(?:[^"]|"")*")', formula)
    for index in range(0, len(parts), 2):
        parts[index] = reference.sub(replace, parts[index])
    return "".join(parts)


def stored_value(cell, shared_strings):
    value = cell.find("m:v", NS)
    cell_type = cell.attrib.get("t")
    if cell_type == "inlineStr":
        return {"string": "".join(node.text or "" for node in cell.findall(".//m:t", NS))}
    if value is None:
        return None
    raw = value.text or ""
    if cell_type == "s":
        return {"string": shared_strings[int(raw)]}
    if cell_type in ("str", "d"):
        return {"string": raw}
    if cell_type == "b":
        return {"bool": raw == "1"}
    if cell_type == "e":
        return {"error": raw}
    if not raw:
        return {"string": ""}
    try:
        number = float(raw)
        if number.is_integer() and abs(number) < 9_007_199_254_740_992:
            return {"number": int(number)}
        return {"number": number}
    except ValueError:
        return {"string": raw}


def formula_functions(formula):
    without_strings = re.sub(r'"(?:[^"]|"")*"', "", formula)
    return re.findall(r"([A-Za-z_][A-Za-z0-9_.]*)\s*\(", without_strings)


def clean_text(value):
    return value.replace("_x000a_", "\n").replace("_x000d_", "\r").replace("_x0009_", "\t")


def export(workbook_path):
    with ZipFile(workbook_path) as archive:
        shared_strings = []
        if "xl/sharedStrings.xml" in archive.namelist():
            root = ET.fromstring(archive.read("xl/sharedStrings.xml"))
            for item in root.findall("m:si", NS):
                shared_strings.append("".join(node.text or "" for node in item.findall(".//m:t", NS)))

        workbook = ET.fromstring(archive.read("xl/workbook.xml"))
        relationships = ET.fromstring(archive.read("xl/_rels/workbook.xml.rels"))
        relationship_targets = {rel.attrib["Id"]: rel.attrib["Target"] for rel in relationships}
        sheet_paths = {}
        sheet_order = []
        for sheet in workbook.find("m:sheets", NS):
            name = sheet.attrib["name"]
            target = relationship_targets[sheet.attrib[qualified(OFFICE_REL, "id")]]
            path = target.lstrip("/") if target.startswith("/") else posixpath.join("xl", target)
            path = posixpath.normpath(path)
            sheet_paths[name] = path
            sheet_order.append(name)

        sheets = []
        shared_masters = {}
        pending_shared = []
        functions = Counter()
        for name in sheet_order:
            root = ET.fromstring(archive.read(sheet_paths[name]))
            dimension = root.find("m:dimension", NS)
            dimension_ref = dimension.attrib.get("ref", "A1") if dimension is not None else "A1"
            last_address = dimension_ref.split(":")[-1]
            max_column, max_row = split_address(last_address)
            cells = []
            for cell in root.findall(".//m:sheetData/m:row/m:c", NS):
                address = cell.attrib["r"]
                formula_node = cell.find("m:f", NS)
                value = stored_value(cell, shared_strings)
                formula = None
                cached = None
                if formula_node is not None:
                    formula_type = formula_node.attrib.get("t")
                    shared_id = formula_node.attrib.get("si")
                    if formula_type == "shared":
                        key = (name, shared_id)
                        if formula_node.text:
                            shared_masters[key] = (address, formula_node.text)
                            formula = formula_node.text
                        else:
                            pending_shared.append((key, address, cell, value))
                            cached = value
                            cells.append({"address": address, "cached": cached})
                            continue
                    else:
                        formula = formula_node.text or ""
                    cached = value
                    functions.update(formula_functions(formula))
                item = {"address": address}
                if formula is not None:
                    item["formula"] = formula
                    if cached is not None:
                        item["cached"] = cached
                elif value is not None:
                    item["value"] = value
                if len(item) > 1:
                    cells.append(item)
            sheets.append({
                "name": name,
                "maxRow": max_row,
                "maxColumn": max_column,
                "cells": cells,
                "xmlRoot": root,
            })

        cell_lookup = {}
        for sheet in sheets:
            for cell in sheet["cells"]:
                cell_lookup[(sheet["name"], cell["address"])] = cell
        for key, address, original_cell, cached in pending_shared:
            if key not in shared_masters:
                raise ValueError(f"Ontbrekende gedeelde formule {key} in {address}")
            origin, master_formula = shared_masters[key]
            sheet_name = key[0]
            formula = translate_formula(master_formula, origin, address)
            functions.update(formula_functions(formula))
            item = cell_lookup[(sheet_name, address)]
            item["formula"] = formula
            if cached is not None:
                item["cached"] = cached

        defined_names = []
        defined_node = workbook.find("m:definedNames", NS)
        if defined_node is not None:
            for node in defined_node:
                name = node.attrib["name"]
                if name.startswith("_xlnm"):
                    continue
                defined_names.append({"name": name, "reference": node.text or ""})

        comments = []
        validations = []
        for sheet in sheets:
            name = sheet["name"]
            root = sheet.pop("xmlRoot")
            sheet_path = sheet_paths[name]
            relationship_path = posixpath.join(posixpath.dirname(sheet_path), "_rels", posixpath.basename(sheet_path) + ".rels")
            if relationship_path in archive.namelist():
                rels = ET.fromstring(archive.read(relationship_path))
                for rel in rels:
                    if not rel.attrib.get("Type", "").endswith("/comments"):
                        continue
                    target = rel.attrib["Target"]
                    comment_path = posixpath.normpath(posixpath.join(posixpath.dirname(sheet_path), target))
                    comment_root = ET.fromstring(archive.read(comment_path))
                    for comment in comment_root.findall(".//m:comment", NS):
                        comments.append({
                            "sheet": name,
                            "address": comment.attrib["ref"],
                            "text": "".join(node.text or "" for node in comment.findall(".//m:t", NS)),
                        })
            validation_root = root.find("m:dataValidations", NS)
            if validation_root is not None:
                for validation in validation_root:
                    formula1 = validation.find("m:formula1", NS)
                    formula2 = validation.find("m:formula2", NS)
                    validations.append({
                        "sheet": name,
                        "cells": validation.attrib.get("sqref", ""),
                        "type": validation.attrib.get("type", ""),
                        "operator": validation.attrib.get("operator", ""),
                        "formula1": formula1.text if formula1 is not None else "",
                        "formula2": formula2.text if formula2 is not None else "",
                        "promptTitle": validation.attrib.get("promptTitle", ""),
                        "prompt": validation.attrib.get("prompt", ""),
                        "errorTitle": validation.attrib.get("errorTitle", ""),
                        "error": validation.attrib.get("error", ""),
                        "allowBlank": validation.attrib.get("allowBlank", "0") == "1",
                    })

        for item in comments + validations:
            for key, value in item.items():
                if isinstance(value, str):
                    item[key] = clean_text(value)

        for sheet in sheets:
            sheet["cells"].sort(key=lambda cell: split_address(cell["address"])[1] * 1000 + split_address(cell["address"])[0])

        result = {
            "formatVersion": 1,
            "source": {
                "fileName": Path(workbook_path).name,
                "application": "Brouwplanner Excel-conversie",
            },
            "sheets": sheets,
            "definedNames": defined_names,
            "comments": comments,
            "validations": validations,
        }
        stats = {
            "sheets": len(sheets),
            "cells": sum(len(sheet["cells"]) for sheet in sheets),
            "formulas": sum(1 for sheet in sheets for cell in sheet["cells"] if "formula" in cell),
            "definedNames": len(defined_names),
            "comments": len(comments),
            "validations": len(validations),
            "functions": dict(sorted(functions.items(), key=lambda item: item[0].upper())),
        }
        return result, stats


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("workbook", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    result, stats = export(args.workbook)
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(stats, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
