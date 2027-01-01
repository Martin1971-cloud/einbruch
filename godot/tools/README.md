# Prüf-Pipeline

- `pruefe_alles.sh`: führt alle Tests in `tests/` headless aus und schreibt eine Zusammenfassung.
  - Aufruf: `GODOT=/pfad/zu/godot tools/pruefe_alles.sh /tmp/pruefung`
  - Vor dem ersten Lauf einmal den Import ausführen: `godot --headless --path . --import`.
  - Rückgabe 0 bei grün, 1 bei Fehlern. Damit lässt sie sich in CI oder vor jedem Release einhängen.
- `balance_lauf.gd`, `kiosk_team.gd`, `kiosk_laerm.gd`: Balancing-Läufe mit Ausgabe (keine Pass/Fail-Prüfung).
- `schema_pruefen.py`: prüft `daten/ziele.json` und `gebaeude/*.json` gegen `daten/schema/*.schema.json`. Außerdem: jedes Ziel hat eine Gebäudedatei mit gleicher ID. Braucht das Python-Paket `jsonschema`.
- `schema_doku.py`: erzeugt `docs/GEBAEUDE_FORMAT.md` aus den Schemata. Mit `--pruefen` nur prüfen, ob die Datei aktuell ist. Schema ändern, dann `python3 tools/schema_doku.py` ausführen.
- `figur/`: 3D-Figur nach Porträt und Ansichten bauen, prüfen und als Spielbilder mit Gehzyklus ablegen. Anleitung: `figur/README.md`.

## Archimesh (für die Säulen in laden_bauen.py)

Blender-Erweiterung für Bauteile der Inneneinrichtung: Türen und Fenster mit Rahmen, Regale, Bücher, Rollos, Jalousien, Leuchten, Säulen, Treppen, Küchenschränke. Die Räume selbst baut weiter das Spiel aus dem Grundriss; aus Archimesh kämen nur einzelne Modelle.

- Fassung 1.2.6 für Blender 5 (mit 5.3.1 erprobt): <https://projects.blender.org/marcoo/archimesh/releases>, `archimesh-1.2.6.zip`, SHA-256 `a35076cd0112f86e7fc7d74add74a485438e7e6a6e845bc9b7ab2ef887a75adb`. Die offizielle Fassung auf extensions.blender.org ist älter und läuft laut Bewertungen nicht ohne Anpassung mit Blender 5.
- Installieren: die Zip-Datei nach `$BLENDER_USER_RESOURCES/extensions/user_default/archimesh/` entpacken, in Blender aktivieren (`bl_ext.user_default.archimesh`). Die Bausteine sind die Operatoren `bpy.ops.mesh.archimesh_*`.
- Lizenz der Erweiterung: GPL 2.0 oder neuer. Die Modelle kommen ohne Texturen; Farben und Material kommen beim Export von uns.
