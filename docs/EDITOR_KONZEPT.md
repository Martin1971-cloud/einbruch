# Gebäude-Editor: Konzept

## Ziel
Ein eigenständiges Programm (EXE), mit dem jedes Gebäude vollständig bearbeitet werden kann:
Grundfläche, Außen- und Innenwände, Türen, Fenster, Treppen, Möbel, Deko, Beute, Lichter und Punkte.
Es soll später wieder in das Spiel integrierbar sein, ohne dass die Daten oder Regeln umgebaut werden müssen.

## Grundsatz
- **Eine Quelle der Wahrheit:** Der Editor liest und schreibt dieselben Dateien `godot/gebaeude/<id>.json`,
  die das Spiel benutzt. Keine zweite Datenform.
- **Eine Regelbasis:** Die Prüfungen (Feldraster, Wandregeln, Türen, Abstände, Erreichbarkeit) sind dieselben
  Funktionen wie im Spiel. Der Editor implementiert keine eigenen Regeln.
- **Universell:** Jedes Gebäude, nicht nur Kuriositätenladen 2.0. Keine Sonderfälle über einzelne IDs.
- **Integrierbar:** Die Editor-Oberfläche ist eine eigene Szene. Sie hängt nur an der Regelbasis, nicht am
  Spielablauf. Später kann dieselbe Szene aus dem Spiel geöffnet werden.

## Umsetzung
- Gleiches Godot-Projekt (`godot/`). Eine zweite Projektkopie würde die Regeln doppeln.
- Eigene Szene `scenes/editor/gebaeude_editor.tscn` mit eigenem Hauptskript.
- Eigenes Export-Preset "Gebäude-Editor" mit dieser Szene als Hauptszene. Ergebnis: eine EXE, die nur den
  Editor startet.
- Das Spiel-Preset bleibt unverändert.

## Bedienung (Umfang)
1. **Gebäude öffnen:** Auswahl aus `gebaeude/`, neues Gebäude anlegen (Name, Grundfläche).
2. **Grundfläche:** Breite und Tiefe in ganzen Feldern. Außenwände werden um die Grundfläche gelegt.
3. **Wände:** Wandlinien ziehen (Feldkante zu Feldkante), löschen, verschieben. Innenwände und Außenwände.
4. **Öffnungen:** Tür (1 Feld, Wand links und rechts oder oben und unten) und Fenster setzen. Glasfronten als
   Reihe von Fensterfeldern zwischen Wandenden.
5. **Treppen:** Stufenfeld setzen, Verbindung EG/OG festlegen.
6. **Möbel und Deko:** Platzieren, drehen, verschieben, entfernen. Abmessungen in ganzen Feldern.
7. **Beute:** Beutestück einem Objekt zuordnen (später).
8. **Lichter, Punkte:** Lichtquellen und Punkte (Eingang, Fluchtwagen, Kasse, Treppe) setzen.
9. **Ebenen:** EG und OG getrennt bearbeiten, gemeinsam ansehen.
10. **Prüfen:** Jede Änderung läuft durch die Regelbasis. Ungültige Stellen werden markiert.
    Speichern nur mit gültigem Stand.
11. **Rückgängig/Wiederholen** für alle Änderungen.

## Regelbasis
Zu prüfen sind mindestens die Regeln aus `docs/RAUMREGELN.md`: Feldraster, Wände als volle Felder,
Türen 1 Feld, Stellfläche ganzzahlig, Gehweg, Bedienstelle, Erreichbarkeit vom Eingang und zwischen den Etagen.

## Tests
- Die Regelbasis bleibt durch die bestehenden Tests abgesichert.
- Für den Editor: Tests für Laden/Speichern (Roundtrip ohne Änderung), für jede Bedienhandlung und für die
  Ablehnung ungültiger Stellen.
- Sichtprüfung: Bilder vom Editor für jedes Gebäude, bevor ich sie Ihnen zeige.

## Offene Punkte (vor dem Bauen zu klären)
- **Zeichnen:** Wände per Maus ziehen, oder über Zahlenfelder eingeben? Ich empfehle beides.
- **Abmessungen der Möbel:** Liegen in den Daten bereits vor oder sollen sie im Editor eingegeben werden?
- **Speicherformat:** Die Datei bleibt `gebaeude/<id>.json`. Änderungen am Format brauchen eine
  Versionsnummer nach `CLAUDE.md`.
