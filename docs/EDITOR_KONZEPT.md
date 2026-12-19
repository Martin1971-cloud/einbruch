# Gebäude-Editor: Konzept und Stand

## Ziel
Ein eigenständiges Programm (EXE), mit dem jedes Gebäude vollständig bearbeitet werden kann:
Grundfläche, Außen- und Innenwände, Türen, Fenster, Treppen, Möbel, Deko, Beute, Lichter und Punkte.
Es soll später wieder in das Spiel integrierbar sein, ohne dass die Daten oder Regeln umgebaut werden müssen.

## Grundsatz
- **Eine Quelle der Wahrheit:** Der Editor liest und schreibt dieselben Dateien `godot/gebaeude/<id>.json`,
  die das Spiel benutzt. Keine zweite Datenform. Das Format beschreibt `godot/daten/schema/gebaeude.schema.json`,
  die Doku dazu ist `docs/GEBAEUDE_FORMAT.md`.
- **Eine Regelbasis:** Die Prüfungen (Feldraster, Wandregeln, Türen, Abstände, Erreichbarkeit) sind dieselben
  Funktionen wie im Spiel. Der Editor implementiert keine eigenen Regeln.
- **Universell:** Jedes Gebäude, nicht nur Kuriositätenladen 2.0. Keine Sonderfälle über einzelne IDs.
- **Integrierbar:** Die Editor-Oberfläche ist eine eigene Szene. Sie hängt nur an der Regelbasis, nicht am
  Spielablauf. Später kann dieselbe Szene aus dem Spiel geöffnet werden.

## Umsetzung
- Gleiches Godot-Projekt (`godot/`). Eine zweite Projektkopie würde die Regeln doppeln.
- Szene `scenes/editor/gebaeude_editor.tscn` mit Hauptskript `scripts/editor/gebaeude_editor.gd`.
- Export-Preset "Gebäude-Editor" mit dieser Szene als Hauptszene. Ergebnis: eine Anwendung, die nur den
  Editor startet. Das Spiel-Preset ist davon unberührt.
- Gemeinsame Werte für Möbel, Bilder, Regeln, Oberflächen, Ziele und Gegenstände liegen in `godot/daten/`.
  Gebäudedateien verweisen nur über IDs darauf.

## Bedienung (Stand)
Der Editor deckt die Punkte ab, die im Editor-Menü und in der Flächenleiste zu sehen sind:
- Gebäude öffnen, Grundfläche ändern.
- Wände, Türen, Fenster, Treppen, Etagen (EG und OG).
- Möbel und Deko platzieren, drehen, verschieben, entfernen.
- Beute und Deko mit Wert oder ohne Wert.
- Oberflächen (Boden, Vorplatz, Außen, Wand) über die Flächenleiste.
- Lichter, Punkte (Eingang, Fluchtwagen, Kasse, Treppe).
- Rückgängig und Wiederholen für alle Änderungen.
- Speichern ist immer möglich. Verstößt der Stand gegen eine Regel, zeigt der Editor den ersten Befund als Hinweis an.

Abmessungen der Möbel kommen aus `daten/moebel.json`. Sie werden im Editor nicht eingegeben.

## Regelbasis
Zu prüfen sind mindestens die Regeln aus `docs/RAUMREGELN.md`: Feldraster, Wände als volle Felder,
Türen 1 Feld, Stellfläche ganzzahlig, Gehweg, Bedienstelle, Erreichbarkeit vom Eingang und zwischen den Etagen.

## Tests
- Die Regelbasis bleibt durch die bestehenden Tests abgesichert (`tests/test_bezuege.gd`, `tests/test_gebaeude_format.gd`,
  `tests/test_deko_abstand.gd`, `tests/test_ueberlappung_2d.gd`).
- Für den Editor: Tests für Laden und Speichern, für die Bedienhandlungen und für die Ablehnung ungültiger Stellen
  (`tests/test_editor_*.gd`).
- Die Gebäudedaten gegen das Schema prüft `tools/schema_pruefen.py`. Die Doku prüft `tools/schema_doku.py --pruefen`.

## Änderungen am Format
Änderungen am Speicherformat brauchen eine Versionsnummer nach `godot/CLAUDE.md` und eine Anpassung des Schemas.
Danach die Doku mit `tools/schema_doku.py` neu erzeugen.
