# Balancing: Stand und offene Punkte

Stand: Werte aus `godot/gebaeude/*.json` und `godot/tests/balance_lauf.gd` (ohne Grafik, alle Läufe ohne Alarm).
Die Zahlen werden neu erzeugt, wenn sich Gebäudedaten, Hehler-Sätze oder Kosten ändern:

    godot --headless --path godot --script res://tests/balance_lauf.gd

Die Spalte „Pers.“ zählt den Fahrer Otto mit. „Fahrer plus zwei weitere“ ist also die 3-Personen-Zeile.

## Begriffe

- **Beute gesamt:** Summe aller Beuteobjekte im Gebäude (Wert in den Gebäudedaten).
- **Erlös:** Auszahlung der Tasche beim besten Hehler (`GameData.auszahlung`, bester Satz aus `GameData.HEHLER`). Der Planer schätzt vorher mit dem Mittelwert über alle Hehler (`GameData.schaetzung`); die Schätzung weicht vom Erlös ab.
- **Laufkosten:** Honorare und Wagenmiete je Team.
- **Erstausstattung:** Werkzeuge und Kleidung für das Team, beim gekauften Wagen auch der Kaufpreis.
- **Kontostand:** Startgeld (12.000 €) − Erstausstattung + Erlös − Laufkosten.

## Gebäude

| Gebäude | Beute gesamt | Erlös (bester Hehler, Lauf) | Status |
|---|---|---|---|
| Kiosk „Zum Anker“ | 28.000 € (Kasse 6.000 €, Wertschrank 22.000 €) | 25.200 € | Balance-Lauf geprüft |
| Kuriositätenladen „Alte Gasse 7“ | 57.500 € (13 Beuteobjekte) | 1.500 bis 15.000 € (bis 26.000 € bei getrennten Teilen) | Balance-Lauf geprüft, Werte offen |
| Museum | — | — | Noch nicht gebaut und nicht bewertet |
| Testhaus | 530.000 € | — | nur Prüfgebäude, kein Spielziel |

Hinweis zur Vorschau im Planer: Der Kiosk zeigt dort „Beutewert 24.000 – 32.000 €“. Das ist eine Spanne der Planung, nicht der Wert aus den Gebäudedaten (28.000 €).

## Ergebnisse des Balance-Laufs (Stand dieser Runde)

Teams mit mehr Personen als Sitze im Wagen brechen ab (ABBRUCH, Erlös 0). Sitze: Kleinwagen und Sportwagen 2, Kleinlaster 3, Limousine 4, Kombi 5.

### Kiosk
- Limousine, Kombi: alle Teams von 2 bis 4 Personen entkommen mit positivem Ergebnis. Die Gewinne sinken mit der Teamgröße durch die Laufkosten: 17.500 € bei 2 Personen, 8.000 € bei 4 Personen (Limousine).
- Kleinlaster: 2 und 3 Personen positiv (+19.000 € und +13.000 €), 4 Personen Abbruch.
- Kleinwagen: 2 Personen positiv (+19.000 €), ab 3 Personen Abbruch.
- Sportwagen: 2 Personen positiv (+19.000 €), ab 3 Personen Abbruch. Der Kaufpreis drückt den Kontostand auf −11.500 €.
- Aufgaben verteilt (Team 2 bis 4 im Limousine): alle positiv (+17.500 bis +8.000 €), Zeit 62 bis 64 s.

### Kuriositätenladen
- Limousine: Erlös 15.000 €. 2 Personen +7.300 €, 3 Personen +1.300 €, 4 Personen −2.200 €.
- Kleinlaster: Erlös 15.000 €. 2 Personen +8.800 €, 3 Personen +2.800 €, 4 Personen Abbruch.
- Kombi: Erlös 15.000 €. 2 Personen +8.800 €, 3 Personen +2.800 € (Kontostand −800 €), 4 Personen −700 €.
- Kleinwagen: Erlös 7.500 €. 2 Personen +1.300 €, ab 3 Personen Abbruch.
- Sportwagen: Erlös 1.500 €. 2 Personen −4.700 €, ab 3 Personen Abbruch.
- Teodor und Otto mit getrennten Teilen (2 Personen): Limousine +14.100 €, Kleinwagen +14.800 €, Kleinlaster +19.800 €, Kombi +18.800 €, Sportwagen −4.700 €.

Die Auszahlung hängt also stark vom Wagen ab: Die schweren Beuteobjekte (Kassette 5 kg) passen nur in größere Wagen oder werden aufgeteilt.

## Offene Balancing-Punkte

1. **Kuriositätenladen mit 4 Personen:** Limousine −2.200 €, Kombi −700 €. Mit Fahrer plus zwei weiteren (3 Personen) bleibt das Ergebnis bei Limousine, Kleinlaster und Kombi im Plus. Entscheiden: Laufkosten senken, Beute erhöhen oder das Gebäude bewusst für 3 Personen auslegen.
2. **Geldmangel:** Das Geld kann nicht ins Minus gehen, weil Auftragsstart und Kauf es prüfen. Ist das Geld zu knapp für Miete und Honorare, gibt es heute keinen Hinweis und keinen Weg zurück außer Verkaufen. Vorschlag: Hinweis bei zu knappem Geld, Verkaufen als sichtbarer Ausweg. Entscheiden, ob zusätzlich ausgeführt gesperrt wird.
3. **Teamgröße:** Honorar für kleine Orte senken, eine Warnung im Planer oder den Kiosk bewusst als Einzelstart lassen (Entscheidung offen).
4. **Museum:** noch nicht gebaut. Erst nach dem Bau bewerten (Beute, Polizeizeit, Schwierigkeit der Schlösser und Wachen).
5. **Vorschau-Spanne im Planer:** Die Vorschau zeigt Beutewerte als Spanne. Festlegen, ob die Spanne bleibt oder durch den Erlös ersetzt wird.
6. **Dauer pro Person in der Vorschau:** Eine Anzeige „Dauer mit diesem Teammitglied“ wäre der nächste Schritt.
7. **Spalte „Fahndung“ im Balance-Lauf:** Der Wert ist der Fahndungsstand am Ende des Laufs: Spuren (0,8 je Punkt), Sichtzeit (0,1 je Sekunde), +15 bei Alarm, +40 bei Festnahme (`fence_heat` in `scripts/sim_karte.gd`). Beim Kiosk 1,0 und beim Kuriositätenladen 2,9.

## Erledigt

- Kiosk als Referenz: Beute, Erlös und Teamläufe bestimmt.
- Kuriositätenladen: Beute halbiert (vorher 115.000 €), Erlös über den Hehler berechnet (nicht mehr geschätzt).
- Kiosk-Abbrüche mit Kleinwagen und Sportwagen erklärt: zuerst die Zuladung (Kasse über dem Laderaum), dann die Sitzgrenze. Die Sitze gelten im Planer, in der Simulation und im Balance-Lauf.
- Beute wiegt in kg statt in Größenklassen; der Wagen hat eine Zuladung in kg.
- Testläufe mit verschiedenen Teamgrößen und Wagen (`tests/balance_lauf.gd`).
- Verteilte Arbeit im Team geprüft (Kiosk und Kuriositätenladen).
- Sportwagen-Kaufpreis (42.000 €) ist kein Verlust, sondern Tempo: Der Kauf braucht vorhandenes Geld. Ein Kiosk-Lauf mit 2 Personen bringt etwa 19.000 €, nach rund drei Läufen ist der Wagen bezahlbar. Verkaufen bringt die Hälfte zurück. Der negative Kontostand im Balance-Lauf rechnet vom Startgeld aus und ist kein Kassenstand.

## Noch nicht ausgelagert

Lokalisierung, Profiling, Ruckler, Musik und Quellenhinweise stehen noch im alten Dokument. Sie gehören nicht zum Balancing und sollen in eigene Dateien verschoben werden. Dieser Schritt ist noch offen.
