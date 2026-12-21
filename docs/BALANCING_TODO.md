# Balancing: Stand und offene Punkte

Stand: Werte aus `godot/gebaeude/*.json` und `godot/tests/balance_lauf.gd` (ohne Grafik, alle Läufe ohne Alarm).
Die Zahlen werden neu erzeugt, wenn sich Gebäudedaten, Hehler-Sätze oder Kosten ändern:

    godot --headless --path godot --script res://tests/balance_lauf.gd

## Begriffe

- **Beute gesamt:** Summe aller Beuteobjekte im Gebäude (Wert in den Gebäudedaten).
- **Erlös:** Auszahlung der Tasche beim besten Hehler (`GameData.auszahlung`, bester Satz aus `GameData.HEHLER`). Der Planer schätzt vorher mit dem Mittelwert über alle Hehler (`GameData.schaetzung`); die Schätzung weicht vom Erlös ab.
- **Laufkosten:** Honorare und Wagenmiete je Team.
- **Erstausstattung:** Werkzeuge und Kleidung für das Team.
- **Kontostand:** Startgeld (12.000 €) − Erstausstattung + Erlös − Laufkosten.

## Gebäude

| Gebäude | Beute gesamt | Erlös (bester Hehler, Lauf) | Status |
|---|---|---|---|
| Kiosk „Zum Anker“ | 28.000 € (Kasse 6.000 €, Wertschrank 22.000 €) | 25.200 € | Balance-Lauf geprüft |
| Kuriositätenladen „Alte Gasse 7“ | 57.500 € (13 Beuteobjekte) | 6.000 bis 33.000 € je nach Wagen und Team | Balance-Lauf geprüft, Werte offen |
| Museum | — | — | Noch nicht gebaut und nicht bewertet |
| Testhaus | 530.000 € | — | nur Prüfgebäude, kein Spielziel |

Hinweis zur Vorschau im Planer: Der Kiosk zeigt dort „Beutewert 24.000 – 32.000 €“. Das ist eine Spanne der Planung, nicht der Wert aus den Gebäudedaten (28.000 €).

## Ergebnisse des Balance-Laufs (Stand dieser Runde)

### Kiosk
- Wagen Limousine, Kombi, Kleinlaster: alle Teams von 2 bis 4 Personen entkommen mit positivem Ergebnis. Die Gewinne sinken mit der Teamgröße durch die Laufkosten: 17.500 € bei 2 Personen, 8.000 € bei 4 Personen (Limousine).
- Wagen Kleinwagen und Sportwagen: Der Lauf bricht ab (ABBRUCH), Erlös 0. Die Ursache ist nicht untersucht.
- Aufgaben verteilt (Team 2 bis 4): alle positiv (+17.500 bis +8.000 €), Zeit 62 bis 64 s.

### Kuriositätenladen
- Wagen Limousine: Erlös 10.900 €. Ab 3 Personen negativ (−2.800 € bei 3, −6.300 € bei 4).
- Wagen Kleinwagen und Sportwagen: Erlös 6.000 €. Ergebnis nur bei 2 Personen knapp im Minus (−200 €), bei mehr Personen negativ.
- Wagen Kleinlaster und Kombi: Erlös 15.000 €. Positiv bei 2 Personen (+8.800 €), bei 4 Personen knapp im Minus (−700 €).
- Teodor und Otto mit getrennten Teilen, Kleinlaster oder Kombi: Erlös 33.000 €, Ergebnis +26.800 € bei 2 Personen. Zeit 264 s.

Die Auszahlung hängt also stark vom Wagen ab: Die schweren Beuteobjekte (Kassette 5 kg) passen nur in größere Wagen oder werden aufgeteilt.

## Offene Balancing-Punkte

1. **Kuriositätenladen mit 3 bis 4 Personen:** Ergebnis negativ. Entscheiden: Laufkosten senken, Beute erhöhen oder das Gebäude bewusst für 2 Personen auslegen.
2. **Kiosk mit Kleinwagen oder Sportwagen:** Lauf bricht ab. Zuerst klären, ob das Absicht ist (Kapazität) oder ein Fehler im Plan.
3. **Teamgröße:** Honorar für kleine Orte senken, eine Warnung im Planer oder den Kiosk bewusst als Einzelstart lassen (Entscheidung offen).
4. **Museum:** noch nicht gebaut. Erst nach dem Bau bewerten (Beute, Polizeizeit, Schwierigkeit der Schlösser und Wachen).
5. **Vorschau-Spanne im Planer:** Die Vorschau zeigt Beutewerte als Spanne. Festlegen, ob die Spanne bleibt oder durch den Erlös ersetzt wird.
6. **Dauer pro Person in der Vorschau:** Eine Anzeige „Dauer mit diesem Teammitglied“ wäre der nächste Schritt.
7. **Spalte „Hitze“ im Balance-Lauf:** Der Wert ist 1,0 beim Kiosk und 2,9 beim Kuriositätenladen. Bedeutung im Code prüfen und in diesem Dokument erklären.

## Erledigt

- Kiosk als Referenz: Beute, Erlös und Teamläufe bestimmt.
- Kuriositätenladen: Beute halbiert (vorher 115.000 €), Erlös über den Hehler berechnet (nicht mehr geschätzt).
- Testläufe mit verschiedenen Teamgrößen und Wagen (`tests/balance_lauf.gd`).
- Verteilte Arbeit im Team geprüft (Kiosk und Kuriositätenladen).

## Noch nicht ausgelagert

Lokalisierung, Profiling, Ruckler, Musik und Quellenhinweise stehen noch im alten Dokument. Sie gehören nicht zum Balancing und sollen in eigene Dateien verschoben werden. Dieser Schritt ist noch offen.
