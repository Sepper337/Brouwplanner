# UX-onderzoek vergelijkbare iOS-brouwapps

## Doel en werkwijze

Voor de UX-verbetering zijn publieke, officiële productpagina's en documentatie vergeleken. Het onderzoek is alleen gebruikt voor interactiepatronen en functiekeuzes. Er is geen code, tekst, beeldmateriaal of merkontwerp van deze apps overgenomen.

## Bekeken apps en bronnen

### Brewfather

- [Brewfather FAQ](https://docs.brewfather.app/faq): eigen fermentables, hop, gisten en overige ingrediënten met specifieke eigenschappen; ook voorraad, kosten, eenheden en timers.
- [Recipe Designer](https://docs.brewfather.app/recipes/designer): directe receptbewerking, ingrediëntsecties, real-time berekeningen, schalen en zichtbare acties voor onder meer dupliceren en verwijderen.
- [App Store-pagina](https://apps.apple.com/us/app/brewfather/id1488585822)

### BeerSmith Mobile

- [Officiële mobiele productpagina](https://beersmith.com/mobile/): volledige receptbewerking, ingrediënten toevoegen, bewerkbare ingrediënt- en profieldata, brouwdagtimers, sessienotities en rekengereedschappen.
- [App Store-pagina](https://apps.apple.com/us/app/beersmith-mobile-home-brewing/id640670118)

### Homebrew Timer

- [App Store-pagina](https://apps.apple.com/us/app/homebrew-timer/id1143607422): eigen ingrediënten, lokaal bewaarde recepten, BeerXML-import, timers en contextuele hulp. De pagina vermeldt bovendien “Data Not Collected”.

## Patronen die in Brouwplanner zijn overgenomen

| Patroon uit de vergelijking | Implementatie in Brouwplanner |
|---|---|
| Verwijderen en dupliceren moeten zichtbaar zijn | **Wijzig** in Recepten, contextmenu, veegacties en een bevestigingsvraag |
| Eigen ingrediënten hebben categorie-specifieke eigenschappen | Lokale editor voor mout, suiker, hop, gist, additief en bier |
| Ingrediëntdata moet direct bruikbaar zijn | Eigen keuzes in de recepteditor kopiëren eigenschappen naar de juiste werkmapcellen |
| Zoeken moet ook eigenschappen vinden | Zoeken in namen, subtitels, eigenschapsnamen en waarden, plus categoriefilter |
| Navigatie en bevestiging moeten voorspelbaar zijn | Vaste Terug/Gereed-acties en sheets met Annuleer/Bewaar |
| Het toetsenbord mag de bediening niet blokkeren | Gereed boven het toetsenbord en sluiten bij interactief scrollen |
| Hulp en gegevens blijven toegankelijk | Bestaande Hulp-tab, uitgebreide handleiding en lokale opslag zonder account |

## Bewust niet overgenomen in deze update

- Accounts, cloudsynchronisatie, analytics en advertising: dit past niet bij het lokale privacymodel van Brouwplanner.
- Voorraad- en kostenadministratie, timers/notificaties en BeerXML-import/export: nuttige kandidaten voor een latere, afzonderlijke update, maar geen onderdeel van deze wijziging.
- Exacte scherminrichting, teksten, iconen of berekeningen van concurrerende apps.

## Resultaat

De update richt zich op de door de gebruiker gemelde problemen: toetsenbord, navigatie, verwijderen, eigen ingrediënten en het opzoeken van eigenschappen. De standaardcatalogus en de bestaande werkmapberekeningen blijven behouden; eigen ingrediënten worden lokaal opgeslagen en alleen bij keuze naar een recept gekopieerd.
