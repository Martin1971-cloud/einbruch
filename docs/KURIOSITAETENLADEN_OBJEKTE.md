# Kuriositätenladen „Alte Gasse 7“: Objekte und Grundflächen

Grundlage: Plan „Kuriositätenladen Alte Gasse 7 (Erdgeschoss und Obergeschoss)“ mit Nummern 1–18.
Maßstab: 1 Feld = 16 Unterfelder (wie im Spiel). Grundflächen sind **Schätzungen aus dem Bild** und müssen bestätigt werden.
Höhen aus `godot/scripts/data.gd` (`OBJEKT_HOEHE`), wo vorhanden. Alles andere ist „offen“.

| Nr. | Objekt | Beute | Etage | Platzierung | Grundfläche (Felder, B × T) | Höhe (m) | Grafik vorhanden | Status |
|---|---|---|---|---|---|---|---|---|
| 1 | Regal (Deko) | nein | EG | Wand, Nordwest | 2 × 1 | 1,9 (R) | `einrichtung/regal.png` | ok |
| 2 | Dekoregal | nein | EG | Wand, Nord | 2 × 1 | 1,9 (R) | `einrichtung/regal.png` | ok |
| 3 | Uhrensammlung | ja | EG | Ständer, frei | 1 × 1 | offen (Vorschlag 1,2) | `beute/uhren.png` (nur eine Uhr) | Grafik für Sammlung fehlt |
| 4 | Silberbesteck | ja | EG | Ständer, frei | 1 × 1 | offen (Vorschlag 1,2) | `beute/besteck.png` | ok |
| 5 | Vitrine (Deko) | nein | EG | frei, Mitte | 1 × 1 | 1,2 (Vorschlag) | `einrichtung/vitrine_korpus.png`, `vitrine_deckel.png` | ok |
| 6 | Glasschrank (Deko) | nein | EG | Wand, Nordost | 2 × 1 | 1,9 (Vorschlag) | `einrichtung/glasschrank.png` | ok |
| 7 | Bild an der Wand | nein | EG | Wand, Ostwand | 1 × 0 (Wandobjekt) | offen | `einrichtung/bild.png` | ok |
| 8 | Gemälde „Landschaft“ | ja | EG | Wand, Westwand | 1 × 0 (Wandobjekt) | offen | `beute/landschaft.png` | ok |
| 9 | Schreibtisch (Deko) | nein | EG | frei, Mitte rechts | 2 × 1 | 0,8 (P) | `einrichtung/schreibtisch.png` | ok |
| 10 | Stuhl (Deko) | nein | EG | am Schreibtisch, Süd | 1 × 1 | 0,9 (stuhl) | `einrichtung/stuhl_sued.png` (37 × 62 px) | Grafik zu klein |
| 11 | Stuhl (Deko) | nein | EG | am Schreibtisch, Süd | 1 × 1 | 0,9 (stuhl) | `einrichtung/stuhl_sued.png` (37 × 62 px) | Grafik zu klein |
| 12 | Treppe nach oben | Treppe | EG | Ostecke, Treppenfeld | 1 × 2 | — | keine | Festlegung nötig |
| 13 | Geldkassette | ja (Bargeld) | EG | Ständer, Mitte rechts | 1 × 1 | 0,5 (kasse) | `beute/kassette.png`, `beute_3d/kassette.png` | ok |
| 14 | Pflanze (Deko) | nein | EG | Ecke, Südost | 1 × 1 | 1,2 (pflanze) | `einrichtung/pflanze.png` (100 px) | 3D-Version klein |
| 15 | Gemmensammlung | ja | OG | Vitrine, Nordwand | 2 × 1 | offen | `beute/gemmen.png` | ok |
| 16 | Gemälde „Porträt“ | ja | OG | Wand, Nordwand links neben der Vitrine (15) | 1 × 0 (Wandobjekt) | offen | `beute/portraet.png` | ok |
| 17 | Antike Pergamente | ja | OG | Tisch, Ostseite | 2 × 1 | offen | `beute/pergamente.png` | ok |
| 18 | Treppe nach unten | Treppe | OG | Westecke, Treppenfeld | 1 × 2 | — | keine | Festlegung nötig |
| + | Dekoregal (neu) | nein | OG | Wand, Nordwand rechts neben der Gemmen-Vitrine | 2,5 × 1 | 1,9 (R) | `einrichtung/regal.png` | ok, Position nach Wunsch |

## Offene Punkte
- Grundflächen bestätigen (besonders Nr. 3, 4, 15, 17 und die Wandobjekte).
- Höhen für Vitrinen, Bild, Gemälde und Sammlungen festlegen.
- Grafik neu: Uhrensammlung (Nr. 3). Stühle (Nr. 10, 11) und Pflanze (Nr. 14) in größerer Auflösung.
- Treppe (Nr. 12, 18): Form im Spiel festlegen (Geometrie oder Grafik).
