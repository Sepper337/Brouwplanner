# Onderzoeksnotities voor voorspellende visuals

## Doel en begrenzing

De drie visuals helpen tijdens het samenstellen van een recept om mogelijke smaakrichtingen en ingrediëntrelaties te verkennen. Ze vormen geen sensorische meting en voorspellen geen gegarandeerd eindresultaat. Er zijn geen externe assets, UI-packages of runtime-netwerkdiensten overgenomen of toegevoegd.

## Bekeken voorbeelden

1. [ASBC Beer Flavor Wheel, Second Edition](https://www.asbcnet.org/publications/Documents/ASBC%20Wheel%20Chart.pdf)
   De concentrische opbouw verbindt basismaken, mondgevoel en aroma met achterliggende oorzaken. Brouwplanner gebruikt een vereenvoudigde eigen indeling met water en gist in het centrum, mout/hop/gist in de eerste ring en 18 specifieke noten in de tweede en derde ring.

2. [Beerwulf — Mark Dredge over het flavour wheel](https://beerwulf.com/blogs/inspiration/flavour-wheel)
   Het praktische, ingrediëntgerichte wiel laat zien hoe mout, hop, water en gist verschillende aroma's kunnen verklaren. Daarom toont de app bij actieve noten ook de concrete receptbronnen in plaats van alleen een decoratieve cirkel.

3. [Highcharts — Radar chart explained](https://www.highcharts.com/blog/tutorials/radar-chart-explained-when-they-work-when-they-fail-and-how-to-use-them-right/)
   De richtlijn adviseert een beperkt aantal verwante assen, een gemeenschappelijke genormaliseerde schaal en bij voorkeur een nulpunt. De app gebruikt zes assen van 0 tot 1, één polygoon en altijd de echte waarden in tekst. Bij ontbrekende gegevens wordt geen polygoon getekend.

4. [Google Charts — Sankey diagram](https://developers.google.com/chart/interactive/docs/gallery/sankey)
   Een Sankey-diagram is geschikt voor veel-op-veel-relaties met knopen en gewogen verbindingen. De app gebruikt native gebogen lijnen tussen werkelijke ingrediënten en verwachte noten. Lijndikte is alleen een relatieve indicatie binnen het recept, geen exacte chemische grootheid.

## Vertaalregels naar het ontwerp

- Gebruik de bestaande marine-, koper-, moutgoud-, hopgroen-, waterblauw- en gistpaarse thema-kleuren.
- Toon alle 18 wielnoten zwak en accentueer alleen noten met aanwijzingen in het recept of de ingrediëntgegevens.
- Leid moutnoten af uit naam, expliciete notities, EBC en extractaandeel.
- Leid hopnoten af uit expliciete omschrijvingen, hoeveelheid, volume en giftmoment.
- Leid gistnoten alleen af uit expliciete omschrijvingen; generieke “fruitig” wordt geen banaan of appel en negaties zoals “niet zwavelig” worden gerespecteerd.
- Toon minerale brouwzouten als relatie met water, niet als mout-, hop- of gistnoot.
- Plaats de visuals samen in **Bewerken → Overzicht → Voorspeld smaakprofiel**, zonder een extra tab toe te voegen.
- Bied tekstuele bronnen, aswaarden en relatielijsten voor VoiceOver en precieze vergelijking. Respecteer Dynamic Type en vermijd animaties die Reduce Motion zouden moeten onderbreken.
