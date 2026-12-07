# Kuriositätenladen „Alte Gasse 7“: Objekte, Grundflächen und Grafikstatus

Grundlage: Plan „Kuriositätenladen Alte Gasse 7 (Erdgeschoss und Obergeschoss)“ mit Nummern 1–18, plus Dekoregal (neu) und Schreibtisch im OG ohne Nummer.
Maßstab: 1 Feld = 1 m (Raster nach `docs/RAUMREGELN.md`). Grundflächen entsprechen dem Schema `docs/KURIOSITAETENLADEN_GRUNDRISS_SCHEMA.png`.
Höhen aus `godot/scripts/data.gd` (`OBJEKT_HOEHE`), wo vorhanden. Alles andere ist „offen“.

## Objekte

| Nr. | Objekt | Beute | Etage | Platzierung | Grundfläche (Felder, B × T) | Höhe (m) | Grafik im Projekt | Grafikstatus |
|---|---|---|---|---|---|---|---|---|
| 1 | Regal (Deko) | nein | EG | Wand, Nordwest | 2 × 1 | 1,9 (R) | `einrichtung/regal.png` | vorhanden |
| 2 | Regal (Deko) | nein | EG | Nord, eine Reihe von der Wand (Reihe 2) | 3 × 1 | 1,9 (R) | `einrichtung/regal.png` | vorhanden |
| 3 | Uhrensammlung | ja | EG | Ständer, frei | 1 × 1 | offen (Vorschlag 1,2) | `beute/uhren.png` (eine einzelne Taschenuhr) | **neu nötig**: Sammlung |
| 4 | Silberbesteck | ja | EG | Ständer, frei | 1 × 1 | offen (Vorschlag 1,2) | `beute/besteck.png` | vorhanden |
| 5 | Vitrine (Deko) | nein | EG | frei, Mitte | 1 × 1 | 1,2 (Vorschlag) | `einrichtung/vitrine_korpus.png`, `vitrine_deckel.png` | vorhanden (zwei Teile, Zusammensetzung prüfen) |
| 6 | Glasschrank (Deko) | nein | EG | Wand, Nordost | 2 × 1 | 1,9 (Vorschlag) | `einrichtung/glasschrank.png` | vorhanden |
| 7 | Bild an der Wand | nein | EG | Wand, Ostwand | 1 × 0 (Wandobjekt) | offen | `einrichtung/wandbild_landschaft.png` | vorhanden, **nicht im Gebäude eingetragen** |
| 8 | Gemälde „Landschaft“ | ja | EG | Wand, Westwand | 1 × 0 (Wandobjekt) | offen | `beute/landschaft.png` | vorhanden |
| 9 | Schreibtisch (Deko) | nein | EG | frei, Mitte rechts | 2 × 1 | 0,8 (P) | `einrichtung/schreibtisch.png` | vorhanden |
| 10 | Stuhl (Deko), steht südlich des Schreibtischs, blickt nach Norden | nein | EG | am Schreibtisch, Süd | 1 × 1 | 0,9 (stuhl) | `einrichtung/stuhl_nord_kurio.png` (Rückansicht, ca. 224 × 422 px) | **im Projekt**, noch nicht eingebunden |
| 11 | Stuhl (Deko), steht südlich des Schreibtischs, blickt nach Norden | nein | EG | am Schreibtisch, Süd | 1 × 1 | 0,9 (stuhl) | `einrichtung/stuhl_nord_kurio.png` (Rückansicht, ca. 224 × 422 px) | **im Projekt**, noch nicht eingebunden |
| 12 | Treppe nach oben | Treppe | EG | Westwand, Treppenfeld | 1 × 2 | — | `einrichtung/treppe_oben_kurio.png` (Pfeil nach oben, 1 : 2) | **archiviert** (`godot/assets/archiv/objekte/einrichtung/`), nicht eingebunden |
| 13 | Geldkassette | ja (Bargeld) | EG | Tresen, auf der Kasse | 1 × 1 | 0,5 (kasse) | `beute/kassette.png` (Koffer), `beute/kasse.png` (ungeprüft) | entschieden: `kassette.png` (Koffer) |
| 14 | Pflanze (Deko) | nein | EG | Ecke, Südost | 1 × 1 | 1,2 (pflanze) | `einrichtung/2d/pflanze.png` (382 px) | vorhanden, **nicht im Gebäude eingetragen** |
| 15 | Gemmensammlung | ja | OG | Vitrine, Nordwand | 5 × 1 | offen | `beute/gemmen.png` | vorhanden |
| 16 | Gemälde „Porträt“ | ja | OG | Wand, Nordwand links neben der Vitrine (15) | 1 × 0 (Wandobjekt) | offen | `beute/portraet.png` | vorhanden |
| 17 | Antike Pergamente | ja | OG | Tisch, Ostseite | 2 × 1 | offen | `beute/pergamente.png` | vorhanden |
| 18 | Treppe nach unten | Treppe | OG | Westwand, Treppenfeld | 1 × 2 | — | `einrichtung/treppe_unten_kurio.png` (Pfeil nach unten, 1 : 2) | **archiviert** (`godot/assets/archiv/objekte/einrichtung/`), nicht eingebunden |
| + | Dekoregal (neu) | nein | OG | Wand, Nordwand rechts neben der Gemmen-Vitrine | 2 × 1 | 1,9 (R) | `einrichtung/regal.png` | vorhanden, Nummer festlegen |
| * | Schreibtisch | nein | OG | frei, Mitte | 2 × 1 | 0,8 (P) | `einrichtung/schreibtisch.png` | vorhanden, Nummer festlegen |

## Stand im Gebäude (`godot/scripts/data.gd`, Ziel `kuriositaet`)

Die Tabelle oben ist die Planung. Dieser Abschnitt zeigt, was im Gebäude steht.

- **Deko-Objekte (leer, ohne Beute):** Regal Nr. 1 (`deko_regal`, Feld 4,1, 2 × 1), Regal Nr. 2 (`deko_regal_2`, 12,2, 3 × 1), Glasschrank Nr. 6 (`deko_glasschrank`, 15,1, 2 × 1), Vitrine Nr. 5 (`deko_vitrine`, 8,3, 1 × 1), Schreibtisch Nr. 9 (`deko_schreibtisch`, 11,4, 2 × 1), Regal OG (`deko_regal_3`, 12,13, 2 × 1), Schreibtisch OG (`deko_schreibtisch_2`, 7,15, 2 × 1).
- **Beute:** Geldkassette Nr. 13 (14,6, auf der Kasse), Uhren Nr. 3 (4,4), Besteck Nr. 4 (6,4), Landschaft Nr. 8 (3,3, Wand), Gemmen Nr. 15 (5,13, 5 × 1), Porträt Nr. 16 (3,13, Wand), Pergamente Nr. 17 (13,16, 2 × 1).
- **Öffnungen:** 2 Türen (Eingang 7,9; Mitteltür 10,5) und 4 Fenster (Schaufenster 8,0; Ost 17,5; Ost 17,14; Süd 11,19). Die vier Fenster stehen nur in der Liste, nicht in der Tabelle oben.
- **Treppen:** Nr. 12 (3,5 bis 3,6) und Nr. 18 (3,15 bis 3,16), je 1 × 2.
- **Noch nicht eingetragen:** Bild an der Wand Nr. 7, Stühle Nr. 10 und 11, Pflanze Nr. 14.

## Grafikstatus

- **Vorhanden:** 1, 2, 4, 6, 7, 8, 9, 14, 15, 16, 17, +, *
- **Prüfen:** 5 (zwei Teile), 14 (große Version wählen)
- **Entschieden:** 13 Geldkassette = `beute/kassette.png` (Koffer)
- **im Projekt (noch nicht eingebunden):** 3 (Uhrensammlung, `beute/uhren_sammlung_kurio.png`), 10 und 11 (Stühle, `einrichtung/stuhl_*_kurio.png`, vier Ausrichtungen zum Tisch, Nord, Ost, Süd, West)
- **Stühle Ausrichtung:** ein Stuhl blickt immer zum Tisch. „Süd“ = steht südlich des Tisches, blickt nach Norden (Rückansicht).
- **Festlegung:** 12 und 18 (Treppen)

## Auftragsliste für ChatGPT (noch nicht bestellt)

1. **Uhrensammlung (Nr. 3):** Mehrere Taschenuhren auf Tuch oder in einer Vitrine, Draufsicht wie `beute/uhren.png`, 1 × 1 Feld.
2. **Stuhl (Nr. 10, 11):** Erledigt als Entwurf (ChatGPT-Bogen, vier Ausrichtungen). Offen: Übernahme ins Projekt und Entscheidung, ob die vorhandenen `stuhl_*.png` ersetzt werden.

## Offene Punkte
- Grundflächen bestätigen (besonders Nr. 3, 4, 15, 17 und die Wandobjekte).
- Höhen für Vitrinen, Bild, Gemälde und Sammlungen festlegen.
- Nummer für Dekoregal (neu) und OG-Schreibtisch festlegen.
- Stühle (Nr. 10, 11): im Projekt, noch nicht im Gebäude eingebunden. Vorhandene `stuhl_*.png` bleiben unverändert (Entscheidung 7).
- Treppen (Nr. 12, 18): Entwürfe mit Pfeil oben und unten liegen vor, 1 : 2. Übernahme ins Projekt offen.

## Entscheidungen (Stand)

1. **Treppen (12, 18):** zwei Grafiken, eine mit Pfeil nach oben, eine mit Pfeil nach unten.
2. **Seitenverhältnis Treppe:** 1 : 2, exakt (Entwürfe nachgemessen und auf 1 : 2 gestreckt).
3. **Stühle:** Dateinamen nach Blickrichtung, wie im Spiel (`stuhl_nord` = blickt nach Norden).
4. **Nummern:** Dekoregal im OG = 19, Schreibtisch im OG = 20.
5. **Pflanze (14):** große Version `einrichtung/2d/pflanze.png`.
6. **Vitrine (5):** bleibt wie im Spiel, Korpus aufrecht, Deckel oben.
7. **Stühle und Kiosk:** Die neuen Stühle bekommen eigene Dateinamen, der Kiosk bleibt unverändert.
8. **Höhen:** wie im Vorschlag (Uhren, Besteck, Gemmen, Pergamente, Vitrine 1,2 m; Glasschrank und Regal 1,9 m; Geldkassette 0,5 m; Schreibtisch 0,8 m; Stuhl 0,9 m; Pflanze 1,2 m).
9. **Grundflächen:** aus dem Raster-Schema, festgelegt.
10. **Gebäude:** Der Kuriositätenladen wird als Gebäude in `godot/scripts/data.gd` eingetragen. Voraussetzung: Schlösser, Wachen und Beute werden vorher festgelegt.

## Umsetzung offen
- Stuhl-Entwürfe nach Blickrichtung umbenennen (Stand: Dateinamen nach Position, müssen angepasst werden).
- Zwei Treppen-Grafiken mit Pfeil im Verhältnis 1 : 2 erzeugen.
- Entwürfe nach `godot/assets/objekte/` übernehmen, sobald umbenannt.
- Gebäudeeintrag in `data.gd` (Voraussetzungen siehe Punkt 10).

## Korrektur
- Die Tür zwischen den Räumen ist eine Innentür (Mitteltür), keine Hintertür. Eine Hintertür gibt es im Plan nicht.
- Balancing: Innentür (Mitteltür) Schwierigkeit 25 als Platzhalter übernommen (Ja).
- Beute-Werte halbiert: Gesamtbeute 57.500 € (vorher 115.000 €). Verteilung je Objekt:
  - 13 Geldkassette (Bargeld): 20.000 €
  - 16 Gemälde „Porträt“: 12.500 €
  - 8 Gemälde „Landschaft“: 10.000 €
  - 15 Gemmensammlung: 7.500 €
  - 17 Antike Pergamente: 2.500 €
  - 3 Uhrensammlung: 3.000 €
  - 4 Silberbesteck: 2.000 €
  - Summe: 57.500 €

