#!/usr/bin/env python3
import hashlib
import json
import plistlib
import re
import struct
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "Brouwplanner.xcodeproj/project.pbxproj"
APP_GROUP = "group.nl.sepper337.brouwplanner"


def oid(seed):
    return hashlib.md5(seed.encode()).hexdigest()[:24].upper()


def main():
    errors = []
    text = PROJECT.read_text()
    for line_number, line in enumerate(text.splitlines(), 1):
        match = re.match(r"^\s*[A-Za-z_][A-Za-z0-9_]* = ([^\"{(].*);$", line)
        if match and "," in match.group(1):
            errors.append(f"Niet-geciteerde komma in projectinstelling op regel {line_number}: {line.strip()}")
    definitions = re.findall(r"^\s*([0-9A-F]{24}) = \{", text, re.MULTILINE)
    duplicates = sorted({identifier for identifier in definitions if definitions.count(identifier) > 1})
    if duplicates:
        errors.append(f"Dubbele object-IDs: {duplicates}")
    defined = set(definitions)
    referenced = set(re.findall(r"\b[0-9A-F]{24}\b", text))
    missing = sorted(referenced - defined)
    if missing:
        errors.append(f"Ongedefinieerde object-referenties: {missing}")

    app_files = list((ROOT / "Brouwplanner").rglob("*.swift"))
    test_files = list((ROOT / "BrouwplannerTests").rglob("*.swift"))
    widget_files = list((ROOT / "BrouwplannerWidgets").rglob("*.swift"))
    widget_source_files = widget_files + [
        ROOT / "Brouwplanner/Storage/WidgetSnapshotStore.swift",
        ROOT / "Brouwplanner/Storage/SecureJSONFile.swift",
    ]
    entitlements_file = ROOT / "Brouwplanner/Brouwplanner.entitlements"
    widget_info_plist = ROOT / "BrouwplannerWidgets/Info.plist"
    expected_files = app_files + test_files + widget_files
    expected_files += list((ROOT / "Tools").glob("*.py"))
    expected_files += [
        ROOT / "Brouwplanner/Resources/workbook.json",
        ROOT / "Brouwplanner/Assets.xcassets",
        entitlements_file,
        widget_info_plist,
        ROOT / "README.md",
    ]
    for path in expected_files:
        if f'path = "{path.name}"' not in text:
            errors.append(f"Bestand ontbreekt in Xcode-project: {path.relative_to(ROOT)}")

    for required in [
        "com.apple.product-type.application",
        "com.apple.product-type.app-extension",
        "com.apple.product-type.bundle.unit-test",
        "nl.sepper337.brouwplanner",
        "nl.sepper337.brouwplanner.widgets",
        "nl.sepper337.brouwplannerTests",
        "BrouwplannerWidgets.appex",
        'INFOPLIST_FILE = "BrouwplannerWidgets/Info.plist"',
        "IPHONEOS_DEPLOYMENT_TARGET = 17.0",
        "GENERATE_INFOPLIST_FILE = YES",
        "CURRENT_PROJECT_VERSION = 1",
        "INFOPLIST_KEY_CFBundleURLTypes",
        "CFBundleURLSchemes = (brouwplanner)",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad",
        "UIInterfaceOrientationPortraitUpsideDown",
        "INFOPLIST_KEY_UIRequiresFullScreen = NO",
        'TARGETED_DEVICE_FAMILY = "1,2"',
        "dstSubfolderSpec = 13",
        "Embed Foundation Extensions",
    ]:
        if required not in text:
            errors.append(f"Ontbrekende projectinstelling: {required}")
    if "INFOPLIST_KEY_NSExtension" in text:
        errors.append("Gebruik het expliciete widget-Info.plist in plaats van INFOPLIST_KEY_NSExtension")
    entitlements_setting = 'CODE_SIGN_ENTITLEMENTS = "Brouwplanner/Brouwplanner.entitlements"'
    if text.count(entitlements_setting) != 4:
        errors.append("App en widget moeten elk in Debug en Release dezelfde entitlements gebruiken")

    try:
        entitlements = plistlib.loads(entitlements_file.read_bytes())
        if entitlements.get("com.apple.security.application-groups") != [APP_GROUP]:
            errors.append(f"Entitlements moeten uitsluitend app group {APP_GROUP} bevatten")
    except Exception as error:
        errors.append(f"Ongeldig entitlements-bestand: {error}")

    try:
        widget_info = plistlib.loads(widget_info_plist.read_bytes())
        extension = widget_info.get("NSExtension")
        if not isinstance(extension, dict) or extension.get("NSExtensionPointIdentifier") != "com.apple.widgetkit-extension":
            errors.append("Widget-Info.plist mist het NSExtension-dictionary voor com.apple.widgetkit-extension")
    except Exception as error:
        errors.append(f"Ongeldig widget-Info.plist: {error}")

    widget_phase_id = oid("phase-widget-sources")
    widget_phase = re.search(
        rf"{widget_phase_id} = {{isa = PBXSourcesBuildPhase;.*?files = \((.*?)\);",
        text,
        re.DOTALL,
    )
    if widget_phase is None:
        errors.append("Widget-bronnenfase ontbreekt")
    else:
        for path in widget_source_files:
            build_id = oid("widget-build-" + str(path.relative_to(ROOT)))
            if build_id not in widget_phase.group(1):
                errors.append(f"Bestand ontbreekt in widgettarget: {path.relative_to(ROOT)}")

    scheme_path = ROOT / "Brouwplanner.xcodeproj/xcshareddata/xcschemes/Brouwplanner.xcscheme"
    scheme = ET.parse(scheme_path)
    for reference in scheme.findall(".//BuildableReference"):
        identifier = reference.attrib.get("BlueprintIdentifier", "")
        if identifier not in defined:
            errors.append(f"Scheme verwijst naar onbekend target: {identifier}")
    widget_references = scheme.findall(".//BuildableReference[@BlueprintName='BrouwplannerWidgets']")
    if len(widget_references) != 1 or widget_references[0].attrib.get("BuildableName") != "BrouwplannerWidgets.appex":
        errors.append("Scheme moet het widgettarget BrouwplannerWidgets.appex precies één keer bouwen")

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

    design_files = {
        "01-recepten.png": (780, 1688),
        "02-recept.png": (780, 1688),
        "03-brouwstaat.png": (780, 1688),
        "04-catalogus.png": (780, 1688),
        "05-hulp.png": (780, 1688),
        "overzicht.png": (2040, 944),
        "overzicht-full.png": (4080, 1888),
    }
    design_document = (ROOT / "Design/DESIGN.md").read_text()
    ipad_design_document = ROOT / "Design/IPAD-ONTWERP.md"
    if not ipad_design_document.is_file():
        errors.append("Design/IPAD-ONTWERP.md ontbreekt")
    elif "](IPAD-ONTWERP.md)" not in design_document:
        errors.append("DESIGN.md linkt niet naar het adaptieve iPad-ontwerp")
    for name, expected_size in design_files.items():
        path = ROOT / "Design" / name
        if not path.is_file():
            errors.append(f"Designbestand ontbreekt: {name}")
            continue
        data = path.read_bytes()
        if data[:8] != b"\x89PNG\r\n\x1a\n":
            errors.append(f"Designbestand is geen geldige PNG: {name}")
            continue
        size = struct.unpack(">II", data[16:24])
        if size != expected_size:
            errors.append(f"Verkeerd formaat voor {name}: {size}, verwacht {expected_size}")
        if f"]({name})" not in design_document:
            errors.append(f"Designbestand wordt niet in DESIGN.md getoond: {name}")

    guide_pdf = ROOT / "GEBRUIKERSHANDLEIDING.pdf"
    if not guide_pdf.is_file():
        errors.append("De PDF van de gebruikershandleiding ontbreekt")
    else:
        data = guide_pdf.read_bytes()
        if not data.startswith(b"%PDF-") or not data.rstrip().endswith(b"%%EOF"):
            errors.append("GEBRUIKERSHANDLEIDING.pdf heeft een ongeldige PDF-structuur")
        if len(re.findall(rb"/Type /Page(?!s)\b", data)) < 2:
            errors.append("GEBRUIKERSHANDLEIDING.pdf bevat te weinig pagina's")
    if "](GEBRUIKERSHANDLEIDING.pdf)" not in (ROOT / "README.md").read_text():
        errors.append("De README linkt niet naar de PDF van de gebruikershandleiding")
    if not (ROOT / "SECURITY.md").is_file():
        errors.append("SECURITY.md ontbreekt")
    if "](SECURITY.md)" not in (ROOT / "README.md").read_text():
        errors.append("De README linkt niet naar de securityreview")
    for path in app_files + widget_files:
        source = path.read_text()
        for forbidden in ["URLSession", "NWConnection", "NSExpression", "WKWebView", "JavaScriptCore"]:
            if forbidden in source:
                errors.append(f"Onveilige of buiten scope vallende API {forbidden} in {path.relative_to(ROOT)}")
    widget_source = "\n".join(path.read_text() for path in widget_files)
    for required in [
        "import WidgetKit",
        "BrouwplannerOverzicht",
        ".systemSmall",
        ".systemMedium",
        "brouwplanner://bewerken",
        "brouwplanner://brouwdag",
        "brouwplanner://brouwstaat",
        "WidgetSnapshotStore()",
    ]:
        if required not in widget_source:
            errors.append(f"Ontbrekende widgetfunctionaliteit: {required}")
    content_view = (ROOT / "Brouwplanner/Views/ContentView.swift").read_text()
    for required in ["TabView", "NavigationSplitView", "horizontalSizeClass", "BrewDayModeView"]:
        if required not in content_view:
            errors.append(f"Adaptieve navigatie ontbreekt in ContentView: {required}")
    adaptive_layout = ROOT / "Brouwplanner/Views/BrewAdaptiveLayout.swift"
    if not adaptive_layout.is_file():
        errors.append("BrewAdaptiveLayout.swift ontbreekt")
    else:
        adaptive_source = adaptive_layout.read_text()
        for required in ["BrewAdaptiveGrid", "dynamicTypeSize", "columnCount", "brewContentFrame"]:
            if required not in adaptive_source:
                errors.append(f"Adaptieve layoutcontrole ontbreekt: {required}")

    editor = (ROOT / "Brouwplanner/Views/RecipeEditorView.swift").read_text()
    for section in [
        "GeneralSection",
        "PredictionSection",
        "FermentablesSection",
        "HopsSection",
        "AdditivesSection",
        "MashSection",
        "MeasurementSection",
        "FermentationLogSection",
        "BottlingSection",
        "NotesSection",
    ]:
        count = editor.count(f"{section}(model: model)")
        if count != 1:
            errors.append(f"Receptsectie {section} komt {count} keer voor in de fase-editor; verwachte 1 keer")
    if not (ROOT / "Design/APP-STORE-ONDERZOEK.md").is_file():
        errors.append("Design/APP-STORE-ONDERZOEK.md ontbreekt")
    if "](APP-STORE-ONDERZOEK.md)" not in (ROOT / "Design/DESIGN.md").read_text():
        errors.append("DESIGN.md linkt niet naar het App Store-onderzoek")

    if errors:
        print("Projectcontrole mislukt:")
        for error in errors:
            print(f"- {error}")
        raise SystemExit(1)
    print(json.dumps({
        "status": "geslaagd",
        "objectIDs": len(defined),
        "appSources": len(app_files),
        "testSources": len(test_files),
        "widgetSources": len(widget_files),
        "widgetTargetSources": len(widget_source_files),
        "appGroup": APP_GROUP,
        "formulas": formula_count,
        "designImages": len(design_files),
        "scheme": scheme_path.name,
    }, indent=2))


if __name__ == "__main__":
    main()
