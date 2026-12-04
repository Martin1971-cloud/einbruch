# Kuriositätenladen „Alte Gasse 7“: Objekte, Grundflächen und Grafikstatus

Grundlage: Plan „Kuriositätenladen Alte Gasse 7 (Erdgeschoss und Obergeschoss)“ mit Nummern 1–18, plus Dekoregal (neu) und Schreibtisch im OG ohne Nummer.
Maßstab: 1 Feld = 1 m (Raster nach `docs/RAUMREGELN.md`). Grundflächen entsprechen dem Schema `docs/KURIOSITAETENLADEN_GRUNDRISS_SCHEMA.png`.
Höhen aus `godot/scripts/data.gd` (`OBJEKT_HOEHE`), wo vorhanden. Alles andere ist „offen“.

## Objekte

| Nr. | Objekt | Beute | Etage | Platzierung | Grundfläche (Felder, B × T) | Höhe (m) | Grafik im Projekt | Grafikstatus |
|---|---|---|---|---|---|---|---|---|
| 1 | Regal (Deko) | nein | EG | Wand, Nordwest | 2 × 1 | 1,9 (R) | `einrichtung/regal.png` | vorhanden |
| 2 | Regal (Deko) | nein | EG | Wand, Nord | 3 × 1 | 1,9 (R) | `einrichtung/regal.png` | vorhanden |
| 3 | Uhrensammlung | ja | EG | Ständer, frei | 1 × 1 | offen (Vorschlag 1,2) | `beute/uhren.png` (eine einzelne Taschenuhr) | **neu nötig**: Sammlung |
| 4 | Silberbesteck | ja | EG | Ständer, frei | 1 × 1 | offen (Vorschlag 1,2) | `beute/besteck.png` | vorhanden |
| 5 | Vitrine (Deko) | nein | EG | frei, Mitte | 1 × 1 | 1,2 (Vorschlag) | `einrichtung/vitrine_korpus.png`, `vitrine_deckel.png` | vorhanden (zwei Teile, Zusammensetzung prüfen) |
| 6 | Glasschrank (Deko) | nein | EG | Wand, Nordost | 2 × 1 | 1,9 (Vorschlag) | `einrichtung/glasschrank.png` | vorhanden |
| 7 | Bild an der Wand | nein | EG | Wand, Ostwand | 1 × 0 (Wandobjekt) | offen | `einrichtung/bild.png` | vorhanden |
| 8 | Gemälde „Landschaft“ | ja | EG | Wand, Westwand | 1 × 0 (Wandobjekt) | offen | `beute/landschaft.png` | vorhanden |
| 9 | Schreibtisch (Deko) | nein | EG | frei, Mitte rechts | 2 × 1 | 0,8 (P) | `einrichtung/schreibtisch.png` | vorhanden |
| 10 | Stuhl (Deko) | nein | EG | am Schreibtisch, Süd | 1 × 1 | 0,9 (stuhl) | `einrichtung/stuhl_sued.png` (37 × 62 px) | **neu nötig**: zu klein |
| 11 | Stuhl (Deko) | nein | EG | am Schreibtisch, Süd | 1 × 1 | 0,9 (stuhl) | `einrichtung/stuhl_sued.png` (37 × 62 px) | **neu nötig**: zu klein |
| 12 | Treppe nach oben | Treppe | EG | Westwand, Treppenfeld | 1 × 2 | — | keine | **Festlegung nötig**: Geometrie oder Grafik |
| 13 | Geldkassette | ja (Bargeld) | EG | Ständer, Mitte rechts | 1 × 1 | 0,5 (kasse) | `beute/kassette.png` (Koffer), `beute/kasse.png` (ungeprüft) | entschieden: `kassette.png` (Koffer) |
| 14 | Pflanze (Deko) | nein | EG | Ecke, Südost | 1 × 1 | 1,2 (pflanze) | `einrichtung/pflanze.png` (100 px), `2d/pflanze.png` (382 px) | vorhanden, 3D-Version klein |
| 15 | Gemmensammlung | ja | OG | Vitrine, Nordwand | 5 × 1 | offen | `beute/gemmen.png` | vorhanden |
| 16 | Gemälde „Porträt“ | ja | OG | Wand, Nordwand links neben der Vitrine (15) | 1 × 0 (Wandobjekt) | offen | `beute/portraet.png` | vorhanden |
| 17 | Antike Pergamente | ja | OG | Tisch, Ostseite | 2 × 1 | offen | `beute/pergamente.png` | vorhanden |
| 18 | Treppe nach unten | Treppe | OG | Westwand, Treppenfeld | 1 × 2 | — | keine | **Festlegung nötig**: Geometrie oder Grafik |
| + | Dekoregal (neu) | nein | OG | Wand, Nordwand rechts neben der Gemmen-Vitrine | 2 × 1 | 1,9 (R) | `einrichtung/regal.png` | vorhanden, Nummer festlegen |
| * | Schreibtisch | nein | OG | frei, Mitte | 2 × 1 | 0,8 (P) | `einrichtung/schreibtisch.png` | vorhanden, Nummer festlegen |

## Grafikstatus

- **Vorhanden:** 1, 2, 4, 6, 7, 8, 9, 14, 15, 16, 17, +, *
- **Prüfen:** 5 (zwei Teile), 14 (große Version wählen)
- **Entschieden:** 13 Geldkassette = `beute/kassette.png` (Koffer)
- **Neu nötig:** 3 (Uhrensammlung), 10 und 11 (Stühle in Auflösung und Größe)
- **Festlegung:** 12 und 18 (Treppen)

## Auftragsliste für ChatGPT (noch nicht bestellt)

1. **Uhrensammlung (Nr. 3):** Mehrere Taschenuhren auf Tuch oder in einer Vitrine, Draufsicht wie `beute/uhren.png`, 1 × 1 Feld.
2. **Stuhl (Nr. 10, 11):** Stuhl von Süden, Vorderansicht, ein Feld breit, mindestens 300 px breit.

## Offene Punkte
- Grundflächen bestätigen (besonders Nr. 3, 4, 15, 17 und die Wandobjekte).
- Höhen für Vitrinen, Bild, Gemälde und Sammlungen festlegen.
- Nummer für Dekoregal (neu) und OG-Schreibtisch festlegen.
- Treppen (Nr. 12, 18): Form im Spiel festlegen.
