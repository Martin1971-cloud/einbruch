# Bestand aller Gebäude: Beute, Deko und Grafikstatus

Stand: aus `godot/scripts/data.gd` (`TARGETS` und `DEKO`) gelesen. Alle Koordinaten sind Felder (1 Feld = 1 m).
Grundlage für die Grafikumstellung auf die neuen Objektgrafiken (Vorbild Vitrine A). Gebäude: `kiosk`, `kuriositaet`, `testhaus`. Das geplante Museum ist nicht enthalten, bis es gebaut ist (siehe `PLANUNG` in `tests/test_bezuege.gd`).

Spalten:
- **Beute:** ja, wenn es einen Wert gibt. Deko-Objekte haben keine Beute (`leer`).
- **Wand:** Wandobjekt (Bild, Gemälde).
- **Größe:** `klein`, `mittel`, `gross` wie in den Daten.
- **Grafik heute:** `Bild` = Sprite, `Box` = Quader im Code, `offen` = im Code nicht geprüft, bitte nachsehen.

## kiosk (Karte 12 × 20)

### Beute

| Objekt | Feld | Kategorie | Wand | Größe | Grafik heute |
|---|---|---|---|---|---|
| Kasse | 10,2 | bargeld | nein | mittel | offen |
| Safe | 8,1 | bargeld | nein | mittel | offen |

### Deko (ohne Beute)

| Typ | Rechteck (Felder, x0,y0,x1,y1) | Blick | Grafik heute |
|---|---|---|---|
| Regal | 6,1 (Beute-Eintrag `deko_regal`) | – | offen |
| Zeitungsständer | 6,4 (Beute-Eintrag `deko_zeitung`) | – | offen |
| Pflanze | 11,1–12,2 (176,16,192,32) | – | Bild |
| Stuhl | 11,3–12,4 (176,48,192,64) | west | Bild |
| Runder Tisch | 7,2–8,3 (112,32,128,48) | – | Bild |
| Stuhl | 6,2–7,3 (96,32,112,48) | ost | Bild |
| Stuhl | 7,3–8,4 (112,48,128,64) | nord | Bild |
| Pflanze | 7,5 (112,80,128,96) | – | Bild |

Hinweis: Regal und Zeitungsständer stehen als Beuteeinträge mit `leer`, nicht in `DEKO`.

## kuriositaet (Karte 20 × 20)

### Beute

| Objekt | Feld | Kategorie | Wand | Größe | Grafik heute |
|---|---|---|---|---|---|
| Geldkassette | 15,5 | bargeld | nein | mittel | Bild (Koffer, `kassette.png`) |
| Uhren | 4,4 | schmuck | nein | mittel | offen (Sammlung fehlt, `uhren_sammlung_kurio.png` liegt bereit) |
| Besteck | 6,4 | metall | nein | mittel | Bild |
| Landschaft (Gemälde) | 3,3 | kunst | ja | gross | Bild |
| Gemmen | 5,13 | schmuck | nein | klein | Bild |
| Porträt (Gemälde) | 3,13 | kunst | ja | gross | Bild |
| Pergamente | 13,16 | kunst | nein | mittel | Bild |

### Deko (ohne Beute, Beuteeintrag mit `leer`)

| Typ | Feld | Grafik heute |
|---|---|---|
| Regal (`deko_regal`) | 4,1 | Bild `regal.png` (Plan), im Code offen |
| Holzkommode (`deko_kommode_2`) | 12,1 (an der Nordwand, 2 × 1) | offen |
| Glasschrank (`deko_glasschrank`) | 15,1 | Bild `glasschrank.png` |
| Vitrine (`deko_vitrine`) | 8,3 | Bild, Vitrine A (neu) |
| Schreibtisch (`deko_schreibtisch`) | 11,4 | Bild `schreibtisch.png` |
| Regal OG (`deko_regal_3`) | 12,13 | offen |
| Zeitungsständer OG (`deko_zeitung_2`) | 7,15 | offen |

### Deko-Bilder aus `DEKO` (ohne Beute)

| Typ | Rechteck (Felder, x0,y0,x1,y1) | Blick | Grafik heute |
|---|---|---|---|
| Stuhl | 11,6–12,7 (176,96,192,112) | ost | Bild `stuhl_ost_kurio.png` |
| Stuhl | 13,6–14,7 (208,96,224,112) | west | Bild `stuhl_west_kurio.png` |
| Tisch | 12,6–13,7 (192,96,208,112) | – | Bild `tisch_2x1.png` |
| Tisch | 15,5–16,6 (240,80,256,96) | – | Bild `tisch_2x1.png` (Geldkassette) |
| Pflanze | 16,8–17,9 (256,128,272,144) | – | Bild |
| Pflanze | 11,8–12,9 (176,128,192,144) | – | Bild |
| Pflanze OG | 16,18–17,19 (256,288,272,304) | – | Bild |
| Sessel | 16,6–17,7 (256,96,272,112) | west | Bild |
| Bild (Wand) | 16,3–17,4 (268,56,272,72) | – | Bild `wandbild_landschaft.png` |

Fehlt im Gebäude (laut Bestand): Stühle Nr. 10 und 11 sind in `DEKO` drin. Pflanze Nr. 14 und Bild Nr. 7 sind bereits eingetragen.

## testhaus (Karte 24 × 20)

### Beute

| Objekt | Feld | Kategorie | Wand | Größe | Grafik heute |
|---|---|---|---|---|---|
| Diamant | 4,4 | schmuck | nein | klein | Bild |
| Goldbarren | 12,5 | metall | nein | mittel | Bild |
| Münzen OG | 4,16 | metall | nein | mittel | Bild |
| Gemälde | 3,6 | kunst | ja | gross | Bild |

### Deko

Keine. `DEKO` hat für das Testhaus keine Einträge.

## Nicht in dieser Liste

Türen, Fenster, Alarmpanel, Tresore und Treppen stehen in den Gebäudedaten, aber nicht in dieser Tabelle. Dafür bräuchte es eine zweite Auswertung.

## Offene Punkte für die Umstellung

- Im Code ist für viele Objekte nicht sicher, ob sie als Bild oder als Quader gebaut werden. Das prüfe ich vor dem Rendern.
- `uhren_sammlung_kurio.png` liegt im Projekt, ist aber noch nicht eingebunden.
- Die Gemälde Landschaft und Porträt sind Wandobjekte. Für sie gelten die Regeln für Wandobjekte aus `docs/RAUMREGELN.md`.
