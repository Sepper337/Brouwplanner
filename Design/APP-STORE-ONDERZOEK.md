# App Store-designonderzoek

## Scope

Voor deze redesign zijn officiële App Store-pagina’s, Apple lookup-metadata en tijdelijke verkleinde App Store-screenshots geanalyseerd. De afbeeldingen zijn alleen als visuele referentie gebruikt en worden niet in de repository of app opgenomen. Er is geen concurrerende code, tekst, logo of ander asset gekopieerd.

## Onderzochten apps

| App | Officiële bron | Zichtbare sterktepunten | Toepassing in Brouwplanner |
|---|---|---|---|
| Brewfather | [App Store](https://apps.apple.com/us/app/brewfather/id1488585822) | Donkere modus, duidelijke kaarten, directe receptwaarden, batchtracking en duidelijke primaire acties | Systeemvolgend licht/donker thema, hero-samenvatting en metric-kaarten; geen account of synchronisatie |
| BeerSmith Mobile | [App Store](https://apps.apple.com/us/app/beersmith-mobile-home-brewing/id640670118) | Gegroepeerde editors, Annuleer/Bewaar, categorietabs en een dominante timerverklaringskaart | Duidelijke fasen en consistente acties zonder de dichte menustructuur over te nemen |
| Brewer’s Friend | [App Store](https://apps.apple.com/us/app/brewers-friend/id1580297037) | Compacte metric-grids, contrastrijke oranje acties, lichte en donkere presentatie en uitklapbare secties | Koperen actieknoppen, 2×2-metrics en progressieve disclosure |
| Brew Cloud | [App Store](https://apps.apple.com/us/app/brew-cloud-homebrew-recipes/id1254193793) | Meta-titel-waarde-kaarten, pills en duidelijke secties voor stats en ingrediënten | Scanbare recept- en ingrediëntkaarten met horizontale categoriefilters |
| Brewtist | [App Store](https://apps.apple.com/us/app/brewtist/id1484737801) | Vaste tabnavigatie, statuskleuren en een stapsgewijze brouwdagchecklist | Duidelijke actieve tab en statuskleuren; de kleine ratingssteekproef wordt niet als populariteitsbewijs gebruikt |
| Homebrew Timer | [App Store](https://apps.apple.com/us/app/homebrew-timer/id1143607422) | Tijdlijn in plaats van lange tekst, één dominante statuskaart en contextuele hulp | Samengevatte brouwstaat, uitklapbare details en hulp per hoofdcategorie |

De ratings en featurebeschrijvingen zijn alleen context voor het ontwerp. Er worden geen populariteits- of kwaliteitsclaims over deze apps overgenomen.

## Gekozen designprincipes

1. **Eigen identiteit:** warm koper en moutgoud op een crème achtergrond, met marineblauw voor hero-kaarten. Hopgroen, waterblauw en bessenpaars hebben elk een functionele categorie- of statusrol.
2. **Data boven decoratie:** receptnaam, volume, SG, stamwort, IBU en EBC staan direct bovenaan. Decoratie ondersteunt de hiërarchie en vervangt geen waarden.
3. **Minder scrollen:** de recepteditor krijgt vier horizontale fasen: Overzicht, Ingrediënten, Brouwproces en Afwerking. Vorige/Volgende knoppen geleiden door het recept zonder velden te verwijderen.
4. **Kaarten met betekenis:** iedere kaart heeft een duidelijke titel, optionele icoonbadge en maximaal één primaire actie. Schaduw en randen blijven subtiel in beide moduli.
5. **Sneller filteren:** de catalogus gebruikt horizontale categoriechips en compacte eigenschapsrijen in plaats van een verzonken categoriedropdown.
6. **Brouwstaat in lagen:** kerngegevens en acties staan direct zichtbaar; de volledige monospaced brouwstaat staat in een uitklapbare kaart.
7. **Hulp in categorieën:** Start, Tools en Gegevens splitsen de lange helplijst zonder documentatie of diagnostiek te verwijderen.
8. **Toegankelijk en native:** Dynamic Type, VoiceOver-labels, minimaal 44×44 points voor acties, voldoende contrast en systeemvolgend licht/donker blijven verplicht.

## Privacy en functionaliteit

De redesign verandert het lokale privacymodel niet. Er komen geen accounts, analytics, advertising, cloud synchronisatie, externe UI-packages of netwerkcalls bij. Bestaande formules, lokale opslag, eigen ingrediënten, AirPrint en delen blijven de functionele basis.
