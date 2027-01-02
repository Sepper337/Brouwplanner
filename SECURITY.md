# Securityreview Brouwplanner

## Scope en threat model

Deze review beperkt zich tot de native iOS-app, de WidgetKit-extensie en hun lokale gegevensverwerking. De app en widgets hebben geen accounts, backend, analytics, advertising, cloudsynchronisatie of externe runtime-packages. Er zijn daarom geen CVE’s in derde-partijcomponenten of netwerkspecifieke exploits om te patchen. De relevante risico’s zijn corrupte of kwaadaardige lokale JSON, resource exhaustion, numerieke crashes, onbevoegd meelezen van lokale bestanden en onbedoeld delen van gegevens.

Een gejailbreakte iPhone, een gecompromitteerde Mac of een aanvaller met volledige toegang tot het app-sandbox valt buiten het beveiligingsmodel van de app. Code signing van iOS en de app-sandbox blijven de belangrijkste platformgrenzen.

## Bevindingen en mitigaties

| Gebied | Risico | Mitigatie in deze update |
|---|---|---|
| Recepten en eigen ingrediënten | Onbeperkte JSON-reads kunnen geheugen en CPU uitputten | Begrensde reads met `FileHandle`; maximaal 25 MiB voor recepten en 2 MiB voor eigen ingrediënten; ook writes worden op deze limieten gecontroleerd |
| Lokale bestandstoegang | Symlinks of speciale bestanden kunnen onbedoeld worden gelezen of overschreven | Alleen reguliere bestanden worden geaccepteerd; symlinks en andere bestandstypen worden geweigerd |
| Gevoelige lokale gegevens | Recepten en ingrediëntnotities kunnen langer toegankelijk blijven dan nodig | Bij succesvolle reads en writes worden bestanden naar `Complete File Protection` gemigreerd; de toegewijde opslagmap krijgt hetzelfde protectieniveau bij aanmaak |
| Corrupte of onleesbare opslag | Een lege in-memory staat kon bij een volgende save het oorspronkelijke bestand overschrijven | Mutaties worden per store fail-closed geblokkeerd nadat laden is mislukt; de bestaande bytes blijven ongemoeid |
| Checklistvoortgang | Onbekende, dubbele of te grote lijsten met taak-ID’s kunnen lokale JSON corrupt maken | Maximaal 64 unieke ID’s; alleen de 61 vaste taak-ID’s uit de checklistcatalogus worden geaccepteerd en ongeldige opslag wordt fail-closed geweigerd |
| Gedeeltelijke writes | Een onderbroken write kan JSON beschadigen | Bestaande atomic writes blijven behouden en worden gecombineerd met complete file protection |
| Widgetmomentopname | Gedeelde app-group-JSON kan corrupte of te grote gegevens bevatten en is lokaal zichtbaar voor de extensie | Alleen de beperkte kerngegevens van het geselecteerde recept; maximaal 64 KiB, reguliere bestanden, complete file protection en fail-closed laden naar een lege widgetstaat |
| Widget-deep-links | Een externe of onverwachte URL zou onnodige navigatie kunnen veroorzaken | Alleen het schema `brouwplanner` wordt accepteerd; `bewerken`, `brouwdag`, `brouwstaat` en `checklist` hebben een eigen bestemming en onbekende hosts vallen veilig terug op recepten |
| Datumprecisie | Epoch-conversies kunnen één ULP verschillen bij willekeurige `Date`-waarden | `StorageDateCoder` bewaart de native `timeIntervalSinceReferenceDate`-bitpattern als getagde string; het vorige tagged formaat, legacy numeric en ISO-8601 datums blijven leesbaar |
| Numerieke invoer | `NaN`, oneindig en overflow kunnen berekeningen vergiftigen of JSON-encoding laten mislukken | Eindige-getalcontroles in invoervelden, ingrediënten, formulelexers, `StoredValue` en `ExcelValue`; niet-eindige encoding wordt geweigerd |
| Voorspellende visuals | Ontbrekende of extreme receptwaarden kunnen misleidende grafieken of ongeldige coördinaten veroorzaken | Radarwaarden worden eindig genormaliseerd tot 0…1; ontbrekende waarden blijven `—` en een onvolledig radarprofiel tekent geen polygoon; flowgewichten zijn eindig, positief en uitsluitend relatief |
| RGB- en kleurconversies | Extreme getallen kunnen een runtime-trap veroorzaken bij conversie naar `Int` | Waarden worden als `Double` begrensd vóór de conversie; niet-eindige kleurwaarden vallen terug op een veilige standaard |
| Formule-evaluatie | Kwaadaardige formules zouden code of onbeperkte bereiken kunnen uitvoeren | Geen `eval`, `NSExpression` of dynamische code; alleen een vaste parser en functiewhitelist; cyclustdetectie en maximaal 100.000 cellen per bereik blijven actief; VLOOKUP-kolomconversies zijn begrensd |
| Delen en printen | Gegevens kunnen onbedoeld weglekken | `ShareLink` en AirPrint worden alleen na een expliciete gebruikersactie gebruikt; er is geen stille upload of telemetrie; de brouwstaat is platte tekst, geen CSV-formule-export |
| Secrets en logging | Tokens of persoonlijke gegevens kunnen in logs terechtkomen | De app heeft geen tokens of accounts en logt geen receptinhoud; foutmeldingen blijven lokaal |

## Bestaande maatregelen die behouden blijven

- iOS app-sandbox en code signing voor de meegeleverde werkmap.
- Geen netwerk-API’s, webviews, dynamische libraries of externe Swift-packages.
- Geen algemene Excel- of formule-invoer door gebruikers; receptcellen overschrijven alleen waarden in de vaste werkmap.
- Atomic writes en precieze datum- en waarde-decodering.
- Release-optimalisatie en productvalidatie in het Xcode-project.

## Regressiedekking

`StorageSecurityTests.swift` controleert te grote reads en writes, symlink-weigering, beveiligde round trips, fail-closed gedrag bij corrupte stores, exact round-trippen van native datum-bitpatterns en leesbaarheid van het vorige tagged formaat, weigering van niet-eindige getallen en het begrenzen van extreme RGB- en kleurwaarden. `RecipeStoreTests.swift` controleert daarnaast de lokale widgetmomentopname, het wissen na verwijderen van het laatste recept, brouwdagvoortgang en het weigeren van een extern URL-schema. `BrewChecklistTests.swift` controleert alle 61 taken en hun volgorde, fase- en kolomtellingen, lokale persistentie, correcties, duplicaten, de checklist-deep-link en fail-closed weigering van onbekende taak-ID’s. `BrewPredictiveProfileTests.swift` controleert alle 18 wielnoten, lege en representatieve recepten, ontbrekende hopgegevens, eigen ingrediëntomschrijvingen, negaties bij afwijkende gistnoten, eindige flowgewichten en radarnormalisatie tot 0…1. Bestaande tests controleren dat normale recept- en formulegegevens ongewijzigd blijven werken.

## Validatie en resterende risico’s

Python-projectcontroles, werkmapcontroles en statische diffcontroles kunnen in de Linux-omgeving worden gedraaid. De daadwerkelijke Swift-build en XCTest-suite moeten na deze wijziging op een Mac met Xcode worden gedraaid; de status wordt in PR #2 bijgehouden.

`Complete File Protection` beschermt bestanden terwijl het toestel vergrendeld is, maar vervangt geen versleutelde iOS- of Mac-back-up. Gebruikers blijven zelf verantwoordelijk voor het delen van brouwstaten en voor de betrouwbaarheid van ingrediëntgegevens. Er is bewust geen jailbreakdetectie toegevoegd: die is eenvoudig te omzeilen en biedt geen betrouwbare extra grens.
