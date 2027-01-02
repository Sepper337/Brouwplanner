# Brouwplanner — adaptief iPhone- en iPad-ontwerp

Dit document beschrijft hoe de bestaande Brouwplanner-interface zich aanpast aan de werkelijk beschikbare ruimte. Het is een ontwerpnotitie, geen bewijs dat alle onderstaande scenario's al visueel zijn getest. De bestaande schermafbeeldingen in deze map blijven mock-ups.

## Uitgangspunten

De layout volgt Apple’s richtlijn om **size classes en beschikbare ruimte** te gebruiken, niet een apparaatcheck of een vaste oriëntatie. Daardoor blijft dezelfde code werken op iPhone, iPad, in Split View, in Slide Over en bij een gewijzigd venster.

- **Compact width:** de bestaande zes tabs blijven behouden: Recepten, Bewerken, Checklist, Brouwstaat, Catalogus en Hulp.
- **Regular width:** een native `NavigationSplitView` toont dezelfde zes bestemmingen in een zijbalk. De zijbalk is 240–340 points breed, met 280 points als ideale breedte. De selectie blijft zichtbaar en wordt bewaard.
- **Functionaliteit blijft gelijk.** Een andere navigatievorm mag geen receptacties, deep links, widgets, checklistvoortgang of brouwdagacties laten verdwijnen.
- **Geen geforceerde full-screen iPad-ervaring.** De brouwdagmodus blijft op compact width een full-screen cover en gebruikt op regular width een native sheet. AirPrint krijgt een expliciete bronrechthoek voor de iPad-popover.

## Ruimte en kolommen

`Brouwplanner/Views/BrewAdaptiveLayout.swift` bundelt de gedeelde layoutregels:

| Onderdeel | Compact | Regular |
|---|---:|---:|
| Pagina-padding | 16 pt | 24 pt |
| Maximale algemene contentbreedte | 1120 pt | 1120 pt |
| Maximale formulierbreedte | 960 pt | 960 pt |
| Maximale editorbreedte | 1120 pt | 1120 pt |
| Maximale leesbreedte | 760 pt | 760 pt |
| Maximale visualbreedte | 760 pt | 900 pt |

`BrewAdaptiveGrid` gebruikt native `.adaptive`-gridtracks voor de werkelijk beschikbare breedte. Een breedtecap net vóór de drempel voor een extra kolom begrenst het maximum, terwijl bestaande kolommen mogen verbreden. Er is geen meetstate of preference-feedback meer nodig. De minimale kolombreedte en het maximum verschillen per inhoud: metric-kaarten, cataloguskaarten, checklistfasen, acties en omrekeners krijgen alleen extra kolommen wanneer ze voldoende ruimte hebben. Op compact width blijft de bestaande compacte presentatie behouden; waar twee metric-kaarten naast elkaar passen, blijven dat er twee.

`BrewFormGrid` zet korte invoervelden, berekende waarden en disclosure-groepen op regular width in maximaal twee kolommen. Lange tekstblokken, notities en smaakvisuals behouden de volle breedte. De editor mag daarmee 1120 points breed worden; andere formulieren blijven begrensd tot 960 points. Checklistfasen gebruiken afhankelijk van de breedte twee of drie kolommen.

Bij grote Dynamic Type-stappen worden kolommen bewust verminderd. Vanaf `.xxxLarge` en bij accessibility-groottes gebruikt de grid één kolom. `BrewAccessibilityStack` wisselt horizontale acties en converterrijen naar een verticale stapel. De visuals krijgen op regular width meer breedte en hoogte, maar behouden hun tekstuele alternatieven en exacte waarden. De brouwdag gebruikt tijdlijn en acties alleen naast elkaar vanaf 760 points beschikbare breedte; smallere regular-width vensters stapelen ze.

Receptkaarten behouden hun lijstpresentatie voor veeg- en bewerkacties. Lange editorsecties gebruiken de extra ruimte juist voor korte velden en disclosure-groepen naast elkaar, zonder lange tekstregels onleesbaar breed te maken. De extra ruimte wordt verder gebruikt voor de zijbalk, metric- en catalogusgrids, checklistfasen, brouwdagacties, omrekeners en grotere visuals.

## Navigatie en systeemintegratie

- Het project richt zich met `TARGETED_DEVICE_FAMILY = "1,2"` op iPhone en iPad.
- Alle iPad-oriëntaties zijn toegestaan, inclusief portrait upside-down en beide landscape-richtingen.
- `UIRequiresFullScreen = NO` laat iPadOS multitasking toe; de app forceert dus geen full-screenmodus.
- Safe areas, native lists/forms, navigatiebalken, sheets, contextmenu’s, toetsenbord- en trackpadinteractie blijven systeemgestuurd.
- Bestaande `brouwplanner://`-deep links en widgetacties blijven naar dezelfde bestemmingen wijzen.
- AirPrint gebruikt het gemeten frame van de knop en het actieve window als popover-anchor; bij een nog niet gemeten frame wordt een geldige middenanchor gebruikt.

## Toegankelijkheid en visuele controle

De bestaande semantische kleuren, lichte/donkere modus, Reduce Motion-afhandeling, VoiceOver-labels en tekstuele alternatieven voor grafieken blijven behouden. Nieuw of gewijzigd moet op een fysiek toestel of simulator worden gecontroleerd:

| Scenario | Controle |
|---|---|
| iPhone compact | Zes tabs, alle receptfasen, verwijderen, delen en deep links werken ongewijzigd |
| iPad portrait en landscape | Zijbalkselectie, detailnavigatie en alle zes bestemmingen |
| Split View en Slide Over | Kolommen nemen af zonder overlap, afgekapte acties of verloren selectie |
| Dynamic Type | Grote en accessibility-groottes verminderen kolommen en stapelen horizontale inhoud |
| VoiceOver | Zijbalk, kaarten, checklist, visuals en tekstuele alternatieven zijn bereikbaar |
| Reduce Motion | Bestaande animatie- en grafiekalternatieven blijven werken |
| Licht en donker | Contrast, kaarten, selectie en grafieken blijven leesbaar |
| Toetsenbord en trackpad | Focusvolgorde, Gereed-balk, knoppen en sheets blijven bruikbaar |
| AirPrint en ShareLink | iPad-popover is correct verankerd en printen/delen opent zonder crash |
| Widgets en deep links | Bewerken, Brouwdag, Brouwstaat en Checklist openen de juiste bestemming |

## Apple-bronnen

- [Layout — Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/layout)
- [Split views — Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/split-views)
- [Designing for iPadOS — Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/designing-for-ipados)
- [Typography — Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/typography)
- [NavigationSplitView — Apple Developer Documentation](https://developer.apple.com/documentation/swiftui/navigationsplitview)

Head `1b8b857` is op de Mac met 61 geslaagde tests op zowel iPhone als iPad gevalideerd. De daaropvolgende ruimteoptimalisatie voor grids, editorvelden en checklistfasen vereist een nieuwe build en visuele validatie op beide bestemmingen.
