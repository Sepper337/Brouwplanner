# Brouwplanner — design

Dit is de visuele ontwerprichting voor de vijf hoofdschermen van de app. De afbeeldingen zijn **mock-ups, geen screenshots van een gecompileerde app**. De brouwgegevens zijn fictieve voorbeelden. De bestaande SwiftUI-code vormt de functionele basis; deze bijlage beschrijft hoe de interface verder visueel kan worden afgewerkt.

## Overzicht

![Overzicht van de vijf Brouwplanner-schermen](overzicht.png)

[Open de versie op volledige grootte](overzicht-full.png)

## Ontwerpprincipes

- **Rustig en leesbaar:** veel witruimte, duidelijke kaarten en maximaal één primaire actie per scherm.
- **Warm brouwerijgevoel:** amber als accent, een warme achtergrond en groen voor een geslaagde status.
- **Native iOS-interactie:** de uiteindelijke controls blijven SwiftUI-componenten met systeemgebaren, Dynamic Type en VoiceOver.
- **Data eerst:** brouwwaarden en volgende acties staan boven algemene uitleg.
- **Lokaal en transparant:** opslagstatus en rekenkernstatus zijn zichtbaar, zonder account of cloudbelofte.

Het compacte pixellettertype in de afbeeldingen is alleen voor de mock-ups gebruikt. Gebruik in Xcode het native **San Francisco (system font)**, niet dit pixellettertype.

## Kleurpalette

| Rol | Kleur | Hex |
|---|---|---|
| Accent / primaire actie | Amber | `#C66A1B` |
| Accentachtergrond | Licht amber | `#F3E2D0` |
| Schermachtergrond | Warm wit | `#F5F2EC` |
| Kaarten | Wit | `#FFFFFF` |
| Primaire tekst | Bijna zwart | `#24211D` |
| Secundaire tekst | Warm grijs | `#7A746C` |
| Scheidingslijnen | Licht grijs | `#E4DED4` |
| Geslaagde status | Groen | `#2E7D5B` |
| Achtergrond geslaagde status | Licht groen | `#E3F0E8` |

## Schermen

### 1. Recepten

![Receptenoverzicht](01-recepten.png)

- Recente brouwsels als grote, scanbare kaarten.
- Volume, datum en stamwort in één oogopslag.
- Eén duidelijke knop voor een nieuw brouwsel.
- Lokale opslag en flesvoorraad als secundaire informatie.

### 2. Recept

![Recepteditor](02-recept.png)

- Vier kernwaarden bovenaan: stamwort, begin-SG, kookkleur en bitterheid.
- Daarna volgen de gedetailleerde invoersecties voor grondstoffen en maischschema.
- Uitklaprijen houden lange formulieren overzichtelijk.
- Water en volumes blijven als praktische samenvatting zichtbaar.

### 3. Brouwstaat

![Printbare brouwstaat](03-brouwstaat.png)

- Printen en delen zijn de twee primaire acties.
- Een compacte samenvatting voor tijdens het brouwen.
- Daaronder de volledige brouwstaat in een monospaced lettertype voor AirPrint en delen.

### 4. Catalogus

![Ingrediëntcatalogus](04-catalogus.png)

- Zoeken staat direct onder de titel.
- Filters voor alle ingrediënten, mout, hop en gist.
- Elke rij toont de belangrijkste eigenschap zonder een detailscherm te openen.
- De catalogus bevat 305 bieren en ingrediënten.

### 5. Hulp

![Hulp en gegevens](05-hulp.png)

- Drie startstappen voor nieuwe gebruikers.
- Zichtbare status van de rekenkern.
- Eenheden omrekenen en oorspronkelijke Excel-toelichtingen.
- Benadrukking dat alle gegevens lokaal blijven.

## Navigatie

De onderste tabbalk bevat altijd vijf bestemmingen:

1. **Recepten** — overzicht en receptbeheer.
2. **Recept** — de volledige editor van het geselecteerde brouwsel.
3. **Brouwstaat** — samenvatting, printen en delen.
4. **Catalogus** — zoeken en detailgegevens bekijken.
5. **Hulp** — startuitleg, omrekentools, documentatie en diagnostiek.

De actieve tab gebruikt amber en een gevuld icoon; inactieve tabs gebruiken grijs. Kleur is niet het enige verschil: ook icoonvorm en label blijven zichtbaar.

## Typografie en afstanden

- Schermtitels: groot en vet.
- Sectietitels: klein, amber en eventueel in hoofdletters.
- Waarden: grote, goed leesbare cijfers met bij voorkeur tabulaire cijfers.
- Secundaire gegevens: kleiner en grijs, maar met voldoende contrast.
- Kaartradius: circa 18–22 points.
- Standaardmarge: circa 18–20 points; ruimte tussen kaarten circa 12–16 points.
- Raakvlakken: minimaal 44 × 44 points.

## Toegankelijkheid voor de verdere implementatie

- Ondersteun Dynamic Type en test de langste Nederlandse labels op de grootste tekstgrootte.
- Geef knoppen met alleen een icoon een VoiceOver-label.
- Gebruik voldoende contrast voor amber op wit en grijs op de warme achtergrond.
- Koppel elk invoerveld aan een duidelijk label en een passend toetsenbordtype.
- Maak foutmeldingen niet alleen zichtbaar via rode tekst; gebruik ook een korte uitleg.
- Test de VoiceOver-volgorde van titel, waarden, invoervelden en tabbalk.

## Opnieuw renderen

De mock-ups hebben geen externe dependencies:

```bash
python3 Tools/generate_design.py
python3 Tools/verify_project.py
```

De afzonderlijke schermen zijn 780 × 1688 pixels. `overzicht.png` is 2040 × 944 pixels; `overzicht-full.png` is de versie op volledige grootte.
