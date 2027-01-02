# Werkzeugkatalog

Welche Werkzeuge wir wirklich nutzen. Zuerst hier nachsehen. Ein neues Werkzeug wird nur geprüft, wenn eine Lücke aus diesem Katalog damit geschlossen werden kann; das Ergebnis kommt danach hier hinein, auch ein „Nein“.

## Im Einsatz

| Bereich | Werkzeug | Wofür | Wo | Bekannte Grenzen |
|---|---|---|---|---|
| Figuren | Blender 5.3, MPFB 2 (MakeHuman), OpenCV | Figur nach Porträt und Ansichten, Gehzyklus, Spielbilder | `godot/tools/figur/` | 10 bis 15 Minuten je Figur; für Echtzeit-3D zu schwer |
| Möbel | Poly Haven (CC0) | fertige Möbel mit echten Materialien | `tools/modell_holen.py`, `daten/moebel.json` | Auswahl klein |
| Möbel, Deko | eigene Blender-Skripte | Theke, Tresor, Vitrine, Tische, Regale, Standuhr, Teppiche | `tools/*_bauen.py` | Aufwand je Stück |
| Möbel, Deko (Suche) | Objaverse 1.0 (Hugging Face), nur CC0 und CC BY | einzelne fehlende Stücke | `tools/objaverse_suche.py`, `tools/objaverse_bauen.py`; Lizenz je Modell in `LIZENZ.txt` | Qualität schwankt; CC BY braucht Nennung |
| Deko | Mint.gg (CC0), Poly Haven Lite | zusätzliche Auswahl | `tools/deko_holen.py` | |
| Bauteile | Archimesh (Blender) | Säulen | `tools/README.md` | ohne Texturen |
| Licht und Darstellung | Godot 4.8 (Forward+) | Lampen, Schatten, SSAO, SSIL, Glow | `scripts/screens/execution_welt.gd` | Bildprüfung ohne Grafikkarte ist langsam |
| Raumaufteilung | unsere Raumregeln und der Gebäudeeditor | Grundriss, Gruppen, Prüfungen | `docs/RAUMREGELN.md` | Gestaltung entscheidet ein Mensch am Bild |
| Bildprüfung | `tests/pruef_gebaeude_bild.gd` | Vorher/Nachher-Bilder je Gebäude | `godot/tests/` | |
| Musik | Pixabay | Musikstücke | Nachweis unter Optionen | Vor einem Verkauf klären |

## Rezept: ein Gebäude ausstatten

Immer in dieser Reihenfolge, damit jedes Mal dasselbe herauskommt:

1. Blatt in [AUSSTATTUNG.md](AUSSTATTUNG.md) lesen oder anlegen und freigeben lassen.
2. Suchen: zuerst vorhandene Stücke und Poly Haven, dann Objaverse mit
   `python3 tools/objaverse_suche.py <Ordner> --namen tools/ausstattung_suche.json`.
3. Jeden Treffer ansehen und mit der Wirklichkeit abgleichen (ist es das, Größe, ohne Markennamen); höchstens drei zeigen.
4. Was nicht zu finden ist, selbst bauen.
5. Bauen: Zeile in `tools/bibliothek.tsv`, dann
   `blender -b --factory-startup --disable-autoexec --python tools/bibliothek_bauen.py -- <art>`.
6. Bilder: `godot --path . --script res://tools/modellbilder.gd -- <art>` (unter `xvfb-run`), Urheber in `LIZENZ.txt`.
7. Einrichten nach [RAUMREGELN.md](RAUMREGELN.md), mit `tests/pruef_gebaeude_bild.gd` ansehen: Ist die Ware sichtbar,
   verschwindet nichts hinter der Vorderwand, steht nichts ohne Zweck da?

## Geprüft und nicht im Einsatz

| Werkzeug | Grund | Was wir daraus übernehmen |
|---|---|---|
| Holodeck | Anordnungsrechner läuft ohne KI, die Ergebnisse überzeugen nicht | Regeln: Hauptmöbel zuerst, Rand/Mitte, Abstand nah/fern, Blickrichtung |
| IDesign | keine Lizenzdatei gefunden, braucht GPT-4 | Beziehungen zwischen Möbeln, Vorabprüfung, ob die Gruppe passt |
| SceneWeaver | braucht GPT-Schlüssel, Blender 3.6 | Schleife: einrichten, ansehen, nachbessern |
| Infinigen | fotorealistische Räume, viel zu schwer | Obergrenzen je Raum, Teppiche parallel zur Wand |
| Blender MCP | nicht besser als Skripte | |
| Matterport3D | nur nicht-kommerzielle Forschung | |
| Sweet Home 3D | höchstens als Modellquelle | |
| Roomsmith | Fotos zu Plänen, keine Modelle | |
| Atrium (MIT) | baut Rohbauten in Godot, keine Einrichtung | |
| Roommate (MPL 2.0) | baut Level aus Blöcken mit Regelsätzen, keine Einrichtung | |
| Scene Builder (MIT) | Objekte im Godot-Editor von Hand platzieren; unser Gebäudeeditor kann das | |
| Home Builder, Archimesh (ganze Räume) | Räume baut das Spiel aus dem Grundriss | |
