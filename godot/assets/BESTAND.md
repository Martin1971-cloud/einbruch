# Bestand: Kiosk und Testgebäude

Stand: Grundlage für die Finalisierung. Quelle der Daten: `scripts/data.gd`, Bilder in `assets/`.
Status: ✔ vorhanden und im Spiel, ◐ vorhanden, aber nicht passend oder nicht im Spiel, ✘ fehlt.

## 1. Gebäude

| | Kiosk „Zum Anker“ | Testgebäude |
|---|---|---|
| Etagen | 1 (EG) | 2 (EG, OG), Treppe EG [4,8] → OG [4,20] |
| Boden | `boden_dielen` ✔ | Standard `parkett` ✔ (nicht gesetzt) |
| Innenwand | `wand_putz` ✔ | Standard `mauer` ◐ (nicht gesetzt) |
| Außenwand | `aussen_backstein` ✔ | Standard ◐ (nicht gesetzt) |
| Fenster/Schaufenster | Schaufenster `schaufenster` ✔ (3D und 2D) | keine |
| Türen | Eingangstür (Holz) ✔, Schaufenster ✔ | Eingangstür (Holz) ✔, Stahltür ✔ |
| Alarmanlage | keine | Alarmpanel ✔ (Lampe blinkt, Klappe), Sirene, Scheinwerfer |
| Sensoren | keine | 1 Sensor (Bewegung, Verzögerung 0) |
| Wachen | keine | 1 Wache INDOOR (`g_tres`) |
| Informanten-Karte | nicht nötig | nein (Haupttür per Schloss) |
| Fluchtwagen | Position [5,7] | Position [3,11] |

## 2. Personen (Crew und Wachen)

Spielbilder in der Ausführung (`assets/sprites/`): Crew, Wachen und Polizei aus 3D-Figuren (`tools/figur/`, 8 Richtungen, 24 Gehbilder, 128 × 192). Chefwache und Streifenwache haben keine eigene 3D-Vorlage, sie sind aus der Wache abgeleitet.

| Person | Rolle | Porträt | 3D (8 Bilder) | Draufsicht 2D | Bemerkung |
|---|---|---|---|---|---|
| Otto Brenner | Fahrer, Einbrecher | ✔ | ✔ | ✔ | im Kiosk-Team |
| Teodor Vance | Einbrecher | ✔ | ✔ | ✔ | |
| Greta Lind | Fahrerin | ✔ | ✔ | ✔ | |
| Mira Calder | Planerin | ✔ | ✔ | ✔ | |
| Ilja Brandt | Elektronikerin | ✔ | ✔ | ✔ | |
| Rosa Wendt | Muskelpaket | ✔ | ✔ | ✔ | |
| Wache INDOOR (g_tres) | Wache | – | ✔ (`wache_*`) | ✔ | `figur3d_wache` |
| Polizei Streife | Polizei | – | ✔ (`polizei_*`) | ✔ | `figur3d_wache` |

## 3. Objekte im Spiel

### 3a. Mit Beute (Kiosk)
| Objekt | Art | 3D | 2D | Status |
|---|---|---|---|---|
| Kasse (`kasse`, Bargeld) | Kasse auf Tresen | Kasse + Schublade ◐ | `kasse` Draufsicht ✔ | 3D-Kasse fehlt als eigene Grafik, Kasten |
| Safe (`safe`, 22.000 €) | Wertschrank | `tresor.glb` ✔ (Teile Zu und Offen) | `tresor_zu` ✔, `tresor_offen` ✔ (aus dem Modell) | 2D und 3D aus einer Quelle ✔ |

### 3b. Mit Beute (Testgebäude)
| Objekt | Art | 3D | 2D | Status |
|---|---|---|---|---|
| Diamant (`diamant`, EG) | Vitrine | Vitrine ◐ (Kasten mit Deckel) | `vitrine_zu/offen` ✔ | Vitrine 3D fehlt |
| Goldbarren (`goldbarren`, EG) | Barren auf Tisch oder Kiste (noch offen) | ✔ `beute_3d/goldbarren` (neu erzeugt) | ✔ `beute/goldbarren` | Ort im Spiel noch offen |
| Münzen OG (`muenzen_og`, OG) | Vitrine | ✔ `beute_3d/muenzen_og` (neu erzeugt) | ✔ `beute/muenzen_og` | Ort (Vitrine OG) im Spiel noch offen |
| Gemälde (`gemaelde`, Wand) | Wandbild | ✔ `beute_3d/gemaelde` (neu erzeugt) | ✔ `beute/gemaelde` (neu erzeugt) | vollständig |

### 3c. Ohne Beute (Dekoration)
| Objekt | Ort | 3D | 2D | Status |
|---|---|---|---|---|
| Regal (`deko_regal`, Kiosk) | [7,3] | `regal` ✔ | `einrichtung/2d/regal` ✔ (neu) | Anordnung prüfen |
| Zeitungsständer (`deko_zeitung`, Kiosk) | [9,5] | `zeitungsstaender` ✔ | Dekotyp Z | Anordnung prüfen |
| Tresen (Kiosk) | [10,y] | `tresen` ✔ | Typ H | |
| Vitrine (leer, Testgebäude) | Halle, Tresorraum, OG | `vitrine` ✔ | `vitrine_zu/offen` ✔ | |

**Geldbeutel:** Entscheidung: kein Geldbeutel als Beute. Eine Grafik dafür ist nicht nötig.

## 4. Türen und Fenster
| Element | Gebäude | 3D | 2D | Status |
|---|---|---|---|---|
| Eingangstür (Holz) | Kiosk, Testgebäude | `tuer.glb` (Grab3D) ✔ | `tuer_zu/offen` ✔ | |
| Stahltür | Testgebäude | `tuer.glb` (Stahlfarbe) ✔ | `zustand/2d/stahltuer_zu` ✔ und `stahltuer_offen` ✔ | ✔ im Spiel (Draufsicht über `TUER_ZUSTAND_2D`) |
| Schaufenster | Kiosk | `fenster.glb` (Grab3D) ✔ | `fenster_intakt/zerbrochen` ✔ | |
| Tresortür | Safe | `tuer.glb` ✔ | – | |

## 5. Werkzeuge (Auswahl im Spiel)
Dietrich-Set, Brecheisen, Glasschneider, Stethoskop, Schneidbrenner, Kernbohrer, Dynamit, Lockpick. Grafiken: Werkzeug-Icons vorhanden (13 Werkzeuge im Bestand) ✔.

## 6. Oberflächen
| ID | Art | Datei | Im Spiel |
|---|---|---|---|
| `boden_dielen` | Boden | ✔ | Kiosk |
| `boden_eiche` | Boden | ✔ | Kuriositätenladen (Hold) |
| `boden_schachbrett` | Boden | ✔ | Juwelier (Hold) |
| `boden_marmor` | Boden | ✔ | nicht genutzt |
| `parkett` | Boden | ✔ | Standard |
| `teppich` | Boden | ✔ | Museum (Hold) |
| `laeufer` | Boden | ✔ | nicht genutzt |
| `wand_putz` | Innenwand | ✔ | Kiosk |
| `vertaefelung` | Innenwand | ✔ | Kuriositätenladen (Hold) |
| `mauer` | Wand (Standard) | ✔ | Testgebäude (Standard) |
| `aussen_backstein` | Außenwand | ✔ | Kiosk |
| `aussen_quader` | Außenwand | ✔ | Juwelier (Hold) |
| `aussen_putz` | Außenwand | ✔ | Kuriositätenladen (Hold) |
| `aussen_naturstein` | Außenwand | ✔ | Museum (Hold) |
| `rasen` | außen | ✔ | Standard |

## 7. Offen (Stand heute)
1. **Vitrinen in 3D:** nur Kasten mit Deckel, keine Grafik. Prompt folgt.
2. **Kasse in 3D:** Kasten mit Schublade, keine eigene Grafik.
3. **Wachen-Figuren:** Innen-Wache vorhanden, weitere Figuren (Streife, Chef) nicht im Testgebäude.

Bestätigt: Bestandsliste (Stand nach Rückmeldung), Testgebäude Boden `schiffsboden`, Innenwand `kalkputz`, Außenwand `aussen_putz`.
