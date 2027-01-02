# Brouwplanner

Een native iPhone- en iPad-app in SwiftUI die de aangeleverde Excel-brouwplanner V7F vervangt. De app werkt volledig lokaal, zonder account, netwerkdienst of externe Swift-packages.

[![iOS CI](https://github.com/Sepper337/Brouwplanner/actions/workflows/ios.yml/badge.svg)](https://github.com/Sepper337/Brouwplanner/actions/workflows/ios.yml)

Lees de [gebruikershandleiding](GEBRUIKERSHANDLEIDING.md) of [download de PDF-versie](GEBRUIKERSHANDLEIDING.pdf) voor de snelle start, alle bestemmingen, installatie op je iPhone of iPad en probleemoplossing.

Bekijk de [nieuwe designmock-ups en het designsysteem](Design/DESIGN.md), het [adaptieve iPhone- en iPad-ontwerp](Design/IPAD-ONTWERP.md), het [App Store-designonderzoek](Design/APP-STORE-ONDERZOEK.md), het [onderzoek voor de voorspellende visuals](Design/VISUAL-ONDERZOEK.md) en het eerdere [UX-onderzoek naar vergelijkbare brouwapps](Design/UX-ONDERZOEK.md). Lees ook de [securityreview en genomen mitigaties](SECURITY.md).

## Functionaliteit

- Meerdere recepten met automatisch lokale opslag, dupliceren en zichtbaar verwijderen via Wijzig, een contextmenu of veegacties.
- Een koperen en marineblauwe interface met lichte/donkere modus, hero-metrics en vier receptfasen om lange formulieren op te delen.
- Adaptieve navigatie volgens size classes: zes tabs op compact width en een native zijbalk op regular width. Brede schermen gebruiken responsieve grids, korte editorvelden en checklistfasen in kolommen, grotere visuals en multitasking zonder functionaliteit te verliezen.
- Een procestijdlijn van maischen tot bottelen en een adaptieve brouwdagmodus met corrigeerbare, lokaal bewaarde stapvoortgang per recept.
- Een aparte tab **Checklist** en een uitklapbare checklist in **Brouwproces** met 61 brouwtaken in zes fasen, vijf werkkolommen en lokale voortgang per recept.
- Native kleine en medium beginschermwidgets met lokale app-group-gegevens en deep links naar Bewerken, Brouwdag en Brouwstaat.
- Consistente Terug/Gereed-navigatie en een Gereed-toetsenbordbalk.
- Eigen ingrediënten met categorie-specifieke eigenschappen, lokale opslag, zoeken, filteren, bewerken en verwijderen.
- Alle invoervelden van de Planner en de printbare Brouwtabel.
- Mouten, granen, suikers, extracten, hop, kruiden, brouwzouten en additieven.
- Maischschema's, water- en volumeberekeningen, high-gravity-correcties en rendement.
- EBC-kleur, IBU, SG, °Plato en Brix, inclusief refractometercorrecties.
- Drie receptgestuurde visuals in **Bewerken → Overzicht → Voorspeld smaakprofiel**: een smaakwiel met 18 noten, een radargrafiek met zes genormaliseerde assen en een ingrediëntrelatiediagram. Alle drie zijn duidelijk gemarkeerd als indicatie en hebben een tekstueel alternatief.
- Giststarters, vergistingsgraad, alcohol, restsuiker en bottelsuiker.
- Flesvoorraad, brouwlogboek, notities en een brouwstaat voor AirPrint en delen.
- Doorzoekbare en filterbare catalogus met 54 bieren, 43 mouten/granen, 28 suikers/extracten, 45 hopsoorten, 106 gisten, 29 additieven en je eigen ingrediënten.
- Oorspronkelijke cel-toelichtingen, invoervalidaties en eenhedenomrekening.

## Openen en bouwen

Vereisten: een Mac met Xcode 16 of nieuwer. De deployment target is iOS/iPadOS 17.0.

1. Open `Brouwplanner.xcodeproj` in Xcode.
2. Kies het scheme **Brouwplanner** en een iPhone- of iPad-simulator.
3. Kies bij **Signing & Capabilities** je eigen Apple-team voor een fysiek toestel, zowel voor **Brouwplanner** als voor **BrouwplannerWidgets**.
4. Controleer bij beide targets of de app group `group.nl.sepper337.brouwplanner` is ingeschakeld voor de lokale widgetmomentopname.
5. Druk op **Run** of **Cmd+R**.
6. Draai de tests met **Cmd+U**.

Voor publicatie in de App Store zijn een Apple Developer-account, een uniek bundle-ID naar keuze en het gebruikelijke Apple-reviewproces nodig. Die stappen zijn niet in deze repository uitgevoerd.

## Architectuur

- `Brouwplanner/Engine/WorkbookEngine.swift` evalueert de werkmapformules met celverwijzingen, named ranges, bereiken en formule-overschrijvingen.
- `Brouwplanner/Engine/FormulaParser.swift` ondersteunt de operatoren en functies die deze werkmap gebruikt: `IF`, `VLOOKUP`, `LOOKUP`, `SUM`, `ISNUMBER`, `INT`, `TANH`, `PI` en de native vervanging van `SetRGB`.
- `Brouwplanner/Resources/workbook.json` bevat alle cellen, 563 formules, 79 named ranges, 37 toelichtingen en 27 validaties. Het oorspronkelijke Excel-bestand is tijdens gebruik niet nodig.
- `Brouwplanner/Models/AppModel.swift` koppelt de native schermen aan de rekenkern en receptopslag.
- `Brouwplanner/Models/BrewPredictiveProfile.swift` leidt mout-, hop-, gist- en waterindicaties af uit het huidige recept en begrenst alle radar- en flowwaarden.
- `Brouwplanner/Views/BrewPredictiveVisualsView.swift` tekent het smaakwiel, de radar en de ingrediëntrelaties native in SwiftUI met tekstuele alternatieven.
- `Brouwplanner/Views/BrewAdaptiveLayout.swift` en `ContentView.swift` kiezen navigatie, padding, contentbreedtes en kolommen op basis van size classes, beschikbare breedte en Dynamic Type.
- `Brouwplanner/Models/BrewChecklistCatalog.swift` bevat de 61 vaste taken met fase, werkkolom en een interne unieke taak-ID.
- `Brouwplanner/Storage/RecipeStore.swift` bewaart recepten en hun brouwdag- en checklistvoortgang als JSON in de Application Support-map van de app.
- `Brouwplanner/Storage/CustomIngredientStore.swift` bewaart eigen ingrediënten en hun eigenschappen afzonderlijk als lokale JSON.
- `Brouwplanner/Storage/WidgetSnapshotStore.swift` deelt een begrensde momentopname uitsluitend via de lokale app group met `BrouwplannerWidgets/`.
- `Brouwplanner/Views/` bevat de SwiftUI-schermen, de procestijdlijn, de brouwdagmodus en de AirPrint-brouwstaat.

De rekenkern is specifiek voor deze werkmap en is geen algemene Excel-vervanger.

## Verificatie

Voer de onafhankelijke formulecontrole uit met:

```bash
python3 Tools/verify_workbook.py Brouwplanner/Resources/workbook.json
```

De controle evalueert alle 563 formules en vergelijkt ze met de door Excel opgeslagen resultaten. Alle 562 standaardformules komen overeen. `Planner!Y17` is het enige bewuste verschil: de oude `SetRGB`-macro gaf `#NAME?` in het XLSX-bestand en wordt nu native als RGBA-kleur berekend.

Aanvullende controles:

```bash
python3 -m py_compile Tools/*.py
python3 Tools/verify_project.py
```

De XCTest-suite controleert dezelfde rekenresultaten, alle formuleparsers, catalogusaantallen, herberekening na invoer, formule-overschrijvingen, lokale opslag, brouwdag- en checklistvoortgang, de 61 checklisttaken in vaste werkvolgorde, deep links, widgetmomentopnamen en de eigenschappenoverdracht van eigen ingrediënten. De voorspellende tests dekken alle 18 smaaknoten, zes radarassen, normalisatie en begrenzing, lege en representatieve recepten, ontbrekende gegevens, expliciete gist- en hopomschrijvingen, eigen ingrediënten en eindige ingrediëntrelaties.

Een lokale Linux-omgeving heeft geen Swift-toolchain of Xcode. De GitHub Actions-workflow [.github/workflows/ios.yml](.github/workflows/ios.yml) voert daarom bij elke pull request en push naar `main` twee controles uit:

- **Ubuntu:** Python-compilatie, projectgeneratie, design- en PDF-generatie, projectvalidatie, werkmapvalidatie en diffcontroles.
- **macOS:** Xcode-projectvalidatie gevolgd door een volledige `build test` op dynamisch gekozen iPhone- en iPad-simulators met de nieuwste beschikbare iOS-runtime.

De actuele status verschijnt bij **Checks** in de pull request en op de [Actions-pagina](https://github.com/Sepper337/Brouwplanner/actions).

## Gegevens opnieuw genereren

De gegenereerde bestanden zijn bewust ingecheckt zodat de app direct in Xcode open kan. Na een wijziging in de bronwerkmap:

```bash
python3 Tools/export_workbook.py "/pad/naar/brouwplanner.xlsx" Brouwplanner/Resources/workbook.json
python3 Tools/verify_workbook.py Brouwplanner/Resources/workbook.json
python3 Tools/generate_assets.py
python3 Tools/generate_project.py
python3 Tools/verify_project.py
```

`generate_project.py` overschrijft `project.pbxproj` en het gedeelde scheme. Handmatige wijzigingen in die gegenereerde bestanden gaan daarbij verloren.

## Privacy en bronvermelding

Recepten, brouwdag- en checklistvoortgang, eigen ingrediënten en widgetmomentopnamen verlaten het toestel niet. De widgets gebruiken alleen de lokale app group `group.nl.sepper337.brouwplanner`. Er is geen analytics, advertising, cloudsynchronisatie of netwerkdienst voor widgets ingebouwd.

De bronwerkmap vermeldt R. Baert, Reynaert Wijn & Biergilde en Herman H. voor het tekstbestand/tabel VHF; deze vermeldingen zijn ook in de geëxporteerde werkmapgegevens bewaard.
