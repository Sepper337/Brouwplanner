#!/usr/bin/env python3
import json
import re
import struct
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "Brouwplanner.xcodeproj/project.pbxproj"


def main():
    errors = []
    text = PROJECT.read_text()
    definitions = re.findall(r"^\s*([0-9A-F]{24}) = \{", text, re.MULTILINE)
    duplicates = sorted({identifier for identifier in definitions if definitions.count(identifier) > 1})
    if duplicates:
        errors.append(f"Dubbele object-IDs: {duplicates}")
    defined = set(definitions)
    referenced = set(re.findall(r"\b[0-9A-F]{24}\b", text))
    missing = sorted(referenced - defined)
    if missing:
        errors.append(f"Ongedefinieerde object-referenties: {missing}")

    expected_files = list((ROOT / "Brouwplanner").rglob("*.swift"))
    expected_files += list((ROOT / "BrouwplannerTests").rglob("*.swift"))
    expected_files += list((ROOT / "Tools").glob("*.py"))
    expected_files += [ROOT / "Brouwplanner/Resources/workbook.json", ROOT / "Brouwplanner/Assets.xcassets", ROOT / "README.md"]
    for path in expected_files:
        if f'path = "{path.name}"' not in text:
            errors.append(f"Bestand ontbreekt in Xcode-project: {path.relative_to(ROOT)}")

    for required in [
        "com.apple.product-type.application",
        "com.apple.product-type.bundle.unit-test",
        "nl.sepper337.brouwplanner",
        "nl.sepper337.brouwplannerTests",
        "IPHONEOS_DEPLOYMENT_TARGET = 17.0",
        "GENERATE_INFOPLIST_FILE = YES",
    ]:
        if required not in text:
            errors.append(f"Ontbrekende projectinstelling: {required}")

    scheme_path = ROOT / "Brouwplanner.xcodeproj/xcshareddata/xcschemes/Brouwplanner.xcscheme"
    scheme = ET.parse(scheme_path)
    for reference in scheme.findall(".//BuildableReference"):
        identifier = reference.attrib.get("BlueprintIdentifier", "")
        if identifier not in defined:
            errors.append(f"Scheme verwijst naar onbekend target: {identifier}")

    workbook = json.loads((ROOT / "Brouwplanner/Resources/workbook.json").read_text())
    formula_count = sum(1 for sheet in workbook["sheets"] for cell in sheet["cells"] if "formula" in cell)
    if formula_count != 563:
        errors.append(f"Verwacht 563 formules, gevonden: {formula_count}")
    if len(workbook["definedNames"]) != 79:
        errors.append("Het aantal named ranges is gewijzigd")

    for manifest in (ROOT / "Brouwplanner/Assets.xcassets").rglob("Contents.json"):
        try:
            json.loads(manifest.read_text())
        except Exception as error:
            errors.append(f"Ongeldig assetmanifest {manifest}: {error}")
    icon = ROOT / "Brouwplanner/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    data = icon.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        errors.append("AppIcon.png is geen geldige PNG")
    else:
        width, height = struct.unpack(">II", data[16:24])
        if (width, height) != (1024, 1024):
            errors.append(f"App-icoon heeft verkeerd formaat: {width}x{height}")

    if errors:
        print("Projectcontrole mislukt:")
        for error in errors:
            print(f"- {error}")
        raise SystemExit(1)
    print(json.dumps({
        "status": "geslaagd",
        "objectIDs": len(defined),
        "appSources": len(list((ROOT / "Brouwplanner").rglob("*.swift"))),
        "testSources": len(list((ROOT / "BrouwplannerTests").rglob("*.swift"))),
        "formulas": formula_count,
        "scheme": scheme_path.name,
    }, indent=2))


if __name__ == "__main__":
    main()
