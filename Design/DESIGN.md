# Brouwplanner — nieuw designsysteem

Dit is de visuele en functionele ontwerprichting voor de vernieuwde Brouwplanner-app. De afbeeldingen zijn **mock-ups, geen screenshots van een gecompileerde app**. De brouwgegevens zijn fictief. De officiële App Store-analyse staat in [APP-STORE-ONDERZOEK.md](APP-STORE-ONDERZOEK.md), de adaptieve iPhone- en iPad-richtlijnen in [IPAD-ONTWERP.md](IPAD-ONTWERP.md) en de bronnen voor de voorspellende grafieken in [VISUAL-ONDERZOEK.md](VISUAL-ONDERZOEK.md); er zijn geen concurrerende assets overgenomen.

## Overzicht

![Overzicht van het nieuwe Brouwplanner-design](overzicht.png)

[Open de versie op volledige grootte](overzicht-full.png)

## Designidee: van formulier naar brouwworkflow

De vorige interface bestond voornamelijk uit standaardlijsten en één lange recepteditor. Het nieuwe design maakt van de app een geleide brouwworkflow:

1. **Zie direct waar je staat** via een marineblauwe hero en compacte metric-kaarten.
2. **Kies een duidelijke fase** via horizontale chips in plaats van eindeloos scrollen.
3. **Voer één hoofdtaak uit** met één contrastrijke primaire actie per scherm.
4. **Open details pas wanneer nodig** via disclosure groups en detailkaarten.

## Kleurpalette

Alle kleuren hebben een lichte en donkere variant. De app volgt de systeeminstelling en forceert geen modus.

| Rol | Licht | Donker | Gebruik |
|---|---|---|---|
| Schermachtergrond | `#F4F1EA` | `#101820` | Warme basis zonder vlak wit |
| Kaartoppervlak | `#FFFFFF` | `#1C2632` | Kaarten en invoergroepen |
| Hero | `#17324D` | `#244A64` | Marineblauwe samenvattingskaarten |
| Koper / primaire actie | `#A94F1D` | `#E58A4C` | Knoppen, actieve chips en sectielabels |
| Koper zacht | `#F7E4D2` | `#4A3328` | Actieve achtergronden en badges |
| Primaire tekst | `#17232D` | `#F4F0E8` | Titels en hoofdwaarden |
| Secundaire tekst | `#5B6670` | `#AAB4BE` | Metadata en toelichting |
| Hopgroen | `#2E7D5B` | `#65B891` | Gist, succes en voltooiing |
| Moutgoud | `#D9A83E` | `#E7BD5A` | Mout, kleur en warme metrics |
| Waterblauw | `#3E6B89` | `#7FA8C4` | Water, SG en informatie |
| Bessenpaars | `#75558C` | `#B49AC7` | Additieven en speciale ingrediënten |
| Destructief | `#B84A4A` | `#E07A7A` | Verwijderen en fouten |

De lichte koperkleur heeft een contrast van circa 4,9:1 op de schermachtergrond en 5,5:1 op wit. Secundaire lichte tekst heeft circa 5,2:1 op de schermachtergrond. Donkere varianten worden apart op contrast gecontroleerd.

## Componenten

### BrewTheme

Centrale kleuren, spacing, radii en gradients in `BrewTheme.swift`. Geen losse hex-waarden in individuele schermen.

### BrewCard

Afgeronde kaart met subtiele rand en schaduw, een optionele icoonbadge en consistente padding. Kaarten zijn alleen visueel; bestaande List- en Form-interacties blijven behouden.

### BrewMetricCard

Compacte kaart met categorie-icoon, klein label, grote tabulaire waarde en optionele interpretatie. Kaarten met een info-icoon openen een detail-sheet met contextuele uitleg.

### FermentationTrendView

Native SwiftUI-grafiek voor lokale vergistingsmetingen. Toont SG of temperatuur, periodechips voor 7 dagen, 30 dagen of alles, een tekstuele delta en een lege staat bij minder dan twee metingen. Metingen worden per recept lokaal bewaard.

### BrewPredictiveVisualsView

Drie receptgestuurde indicaties in **Bewerken → Overzicht → Voorspeld smaakprofiel**, gekozen met de bestaande fasechips. Het smaakwiel heeft water en gist in het centrum, mout/hop/gist in ring 1 en 18 noten in ringen 2 en 3. De radar gebruikt zes assen met een nulpunt in het midden en genormaliseerde waarden van 0 tot 1. Het relatiediagram verbindt werkelijke ingrediënten via native gebogen lijnen met verwachte noten of mineraal water.

De visuals gebruiken geen decoratieve vaste receptdata. Mout volgt uit naam, notities, EBC en extractaandeel; hop uit expliciete aroma-omschrijvingen, hoeveelheid, volume en giftmoment; gist alleen uit expliciete omschrijvingen. Generieke fruittermen en negaties worden niet als specifieke noot geïnterpreteerd. Ontbrekende waarden blijven `—`; bij een onvolledige radar verschijnt geen polygoon. Flowlijnen zijn relatief en indicatief. Onder elke visual staan de bronnen of werkelijke waarden als tekst voor VoiceOver en precieze vergelijking. De onderbouwing staat in [VISUAL-ONDERZOEK.md](VISUAL-ONDERZOEK.md).

### BrewProcessTimelineView

Zes opeenvolgende stappen van **Maischen** tot **Bottelen**, met waarden uit het geselecteerde recept. In **Brouwproces** is de tijdlijn alleen-lezen; in de brouwdagmodus zijn de stappen aantikbaar om voortgang te markeren of ongedaan te maken.

### BrewDayModeView

De brouwdagmodus toont een voortgangsbalk, de volgende openstaande stap en directe acties naar **Checklist** en **Brouwstaat**. Op compact width gebruikt hij een full-screen cover; op regular width een native sheet met tijdlijn en acties naast elkaar wanneer de breedte dat toelaat. Voltooide stappen worden per recept lokaal bewaard en blijven na herstarten behouden.

### BrewChecklistView

De tab **Checklist** toont 61 brouwtaken in een vaste werkvolgorde. Zes fasen en vijf werkkolommen blijven zichtbaar; elke taak heeft een eigen afvinkknop en de fase een voortgangsindicator. Dezelfde inhoud is uitklapbaar in **Bewerken → Brouwproces**. Voortgang wordt afzonderlijk per recept lokaal bewaard en kan per taak ongedaan worden gemaakt.

### BrouwplannerWidgets

Native WidgetKit-widgets in kleine en medium formaat met de receptnaam, bierstijl en kerngegevens van het geselecteerde recept. De app bewaart een begrensde momentopname in de lokale app group `group.nl.sepper337.brouwplanner`; de widget ververst maximaal elke 15 minuten en gebruikt geen netwerkdienst. Tikken opent **Bewerken**, terwijl afzonderlijke acties **Brouwdag** en **Brouwstaat** openen.

### BrewPhasePicker

Op compact width horizontaal scrollbare chips met icoon en label; op regular width een adaptieve grid met dezelfde vier fasen. De actieve fase heeft een koperen vulling én een contrasterend label; kleur is niet de enige statusindicator.

### BrewButtonStyle

Een primaire koperen knop, secundaire omlijnde knop en stille tekstknop. Minimale hoogte 48 points, duidelijke pressed state en VoiceOver-label. Animaties respecteren Reduce Motion.

### BrewEmptyState

Een vriendelijke lege staat met groot icoon, korte uitleg en één directe actie in plaats van een kleurloze standaardmelding.

## Schermen

### 1. Recepten

![Nieuw receptenoverzicht](01-recepten.png)

- Hero met aantal recepten en lokale opslagstatus.
- Receptkaarten met biernaam, datum, volume en een categorie-icoon.
- Behoud van EditButton, contextmenu, swipe-acties en bevestigde verwijdering.
- Aantrekkelijke lege staat met directe knop voor een nieuw brouwsel.

### 2. Bewerken

![Nieuwe recepteditor met fasen](02-recept.png)

- Hero met receptnaam, type en bijwerktijd.
- Vier metrics: stamwort, begin-SG, kookkleur en bitterheid.
- Vier fasen: **Overzicht**, **Ingrediënten**, **Brouwproces** en **Afwerking**.
- Vorige/Volgende navigatie onderaan; alle bestaande velden blijven beschikbaar.
- Overzicht: algemene gegevens, metrische voorspelling en de drie interactieve smaakvisuals met tekstuele alternatieven.
- Ingrediënten: mouten, suikers, hop en additieven.
- Brouwproces: zesstapige procestijdlijn, uitklapbare checklist met 61 taken, maischschema en water/volumes.
- Rechtsboven **Brouwdag** voor de adaptieve brouwdagmodus met lokaal bewaarde voortgang.
- Afwerking: vergistingstrend en lokaal meetlog, bottelen en notities.

### 3. Checklist

- Hero met receptnaam, totaalvoortgang en een korte uitleg over de vaste brouwvolgorde.
- Zes fasekaarten: **Voorbereiden**, **Maischen**, **Filteren**, **Koken & koelen**, **Gisten** en **Kuizen**.
- Taken tonen de werkkolom zonder interne administratie of bronverwijzingen.
- Afvinken en ongedaan maken werkt overal hetzelfde en wordt lokaal per recept bewaard.
- Rechtsboven **Brouwdag** opent de adaptieve brouwdagmodus.

### 4. Brouwstaat

![Nieuwe brouwstaat](03-brouwstaat.png)

- Print en Deel als twee duidelijke acties.
- Direct zichtbare water-, IBU- en EBC-metrics.
- Volledige monospaced brouwstaat in een uitklapbare kaart om de initiële scrolllengte te beperken.

### 5. Catalogus

![Nieuwe ingredientcatalogus](04-catalogus.png)

- Hero met catalogustelling en aantal eigen ingrediënten.
- Horizontale categoriechips in plaats van een verzonken dropdown.
- Ingrediëntkaarten met categorie-icoon, naam, eigenschap en chevron.
- Bestaande zoekopdracht, details, eigen ingrediënten en beheer blijven behouden.

### 6. Hulp

![Nieuwe help en gegevens](05-hulp.png)

- Drie categorieën: **Start**, **Tools** en **Gegevens**.
- Start bevat de snelstart en lokale privacystatus.
- Tools bevat omrekeners en verstijfseltemperaturen.
- Gegevens bevat rekenkern, diagnostiek, cel-toelichtingen en invoervalidaties.

## Navigatie en interactie

De app heeft zes bestemmingen: Recepten, Bewerken, **Checklist**, Brouwstaat, Catalogus en Hulp. Op compact width blijven de bestaande tabs met een koperen tint en gevuld icoon behouden. Op regular width toont een native `NavigationSplitView` dezelfde bestemmingen in een persistente zijbalk. De layout volgt size classes en beschikbare breedte, niet het apparaattype of een vaste oriëntatie; Split View, Slide Over en rotatie worden daarom opgevangen. Bestaande keyboard-toolbar, Gereed-acties, sheets en inline bevestigingskaarten blijven functioneel. De widgets gebruiken het lokale URL-schema `brouwplanner` voor **Bewerken**, **Brouwdag** en **Brouwstaat**; de app herkent daarnaast `brouwplanner://checklist`. Andere URL-schema’s worden genegeerd. Zie [IPAD-ONTWERP.md](IPAD-ONTWERP.md) voor de layoutmatrix en validatiechecklist.

## Typografie en afstanden

- Schermtitels: San Francisco Rounded, vet.
- Body en formulieren: native San Francisco.
- Metrics: grote waarden met `.monospacedDigit()` en een korte interpretatie.
- Semantische kleuren: groen voor geldig, amber voor aandacht, rood voor fouten en blauw voor informatie.
- Kaartradius: 20 points; chips: capsule.
- Standaardmarge: 16 points op compact width en 24 points op regular width; kaarttussenruimte: 12–16 points.
- Content is gecentreerd en begrensd tot 1120 points; formulieren tot 960 points, de recepteditor tot 1120 points en leesbare tekst tot 760 points. Native adaptive grids voegen alleen kolommen toe wanneer de beschikbare breedte dat toelaat en begrenzen het maximum net vóór een extra kolom.
- Acties: minimaal 44×44 points, primaire knoppen minimaal 48 points hoog.

## Toegankelijkheid

- Dynamic Type en grote Nederlandse labels testen; grote lettergroottes verminderen kolommen en stapelen horizontale acties en converterrijen.
- Bij Reduce Motion stoppen knopanimaties; grafieken hebben ook een tekstuele samenvatting.
- Icon-only knoppen krijgen een VoiceOver-label.
- Kleur wordt altijd gecombineerd met tekst, icoonvorm of statuslabel.
- Focusvolgorde: hero, metrics, fasekeuze, inhoud, vorige/volgende, tabbalk.
- Licht en donker controleren op contrast en leesbaarheid.
- Bestaande toetsenbord- en VoiceOver-interacties niet vervangen door custom gebaren.

## Mock-ups opnieuw genereren

```bash
python3 Tools/generate_design.py
python3 Tools/verify_project.py
```

De generator gebruikt alleen de Python-standardbibliotheek. De vijf schermen zijn 780 × 1688 pixels; `overzicht.png` is 2040 × 944 pixels en `overzicht-full.png` is de volledige versie.
