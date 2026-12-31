# Prüf-Pipeline

- `pruefe_alles.sh`: führt alle Tests in `tests/` headless aus und schreibt eine Zusammenfassung.
  - Aufruf: `GODOT=/pfad/zu/godot tools/pruefe_alles.sh /tmp/pruefung`
  - Vor dem ersten Lauf einmal den Import ausführen: `godot --headless --path . --import`.
  - Rückgabe 0 bei grün, 1 bei Fehlern. Damit lässt sie sich in CI oder vor jedem Release einhängen.
- `balance_lauf.gd`, `kiosk_team.gd`, `kiosk_laerm.gd`: Balancing-Läufe mit Ausgabe (keine Pass/Fail-Prüfung).
- `schema_pruefen.py`: prüft `daten/ziele.json` und `gebaeude/*.json` gegen `daten/schema/*.schema.json`. Außerdem: jedes Ziel hat eine Gebäudedatei mit gleicher ID. Braucht das Python-Paket `jsonschema`.
- `schema_doku.py`: erzeugt `docs/GEBAEUDE_FORMAT.md` aus den Schemata. Mit `--pruefen` nur prüfen, ob die Datei aktuell ist. Schema ändern, dann `python3 tools/schema_doku.py` ausführen.
- `figur/`: 3D-Figur nach Porträt und Ansichten bauen, prüfen und als Spielbilder mit Gehzyklus ablegen. Anleitung: `figur/README.md`.
