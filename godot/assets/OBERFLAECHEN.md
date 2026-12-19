# Oberflächen (Quelle der Wahrheit)

Jede Kachel liegt als PNG in `assets/tiles/`. Die Tabelle steht in `scripts/data.gd` (`OBERFLAECHEN`).
Gebäude verweisen nur auf diese IDs (`oberflaeche` je Ziel). Der Test `tests/test_oberflaechen.gd` prüft die Bezüge.

| ID | Art | Datei | Status |
|---|---|---|---|
| parkett | boden | parkett.png | Standard im Grundriss |
| teppich | boden | teppich.png | im Spiel (Museum) |
| laeufer | boden | laeufer.png | vorhanden, noch nicht genutzt |
| boden_dielen | boden | boden_dielen.png | im Spiel (Kiosk) |
| boden_eiche | boden | boden_eiche.png | Kuriositätenladen bis zur Umstellung auf Dielen |
| laminate_floor_02 | boden | laminate_floor_02.png | im Spiel (Kuriositätenladen), Laminat von Poly Haven (CC0) |
| ambient_holz_tuer | holz | ambient_holz_tuer.png | Blatt der Haustür, ambientCG (CC0), triplanar mit Tönung |
| stahl_tuer | metall | stahl_tuer.png | Blatt der Metalltür, ambientCG Metal041A (CC0), triplanar mit Tönung |
| ambient_holz_treppe | holz | ambient_holz_treppe.png | rechte Treppenseite, ambientCG (CC0), triplanar mit Tönung |
| boden_schachbrett | boden | boden_schachbrett.png | im Spiel (Juwelier) |
| boden_marmor | boden | boden_marmor.png | vorhanden, noch nicht genutzt |
| wand_putz | wand | wand_putz.png | im Spiel (Innenwände) |
| vertaefelung | wand | vertaefelung.png | im Spiel (Kuriositätenladen) |
| wand_streifen | wand | wand_streifen.png | Tapete, nicht genutzt |
| wand_damast_gruen | wand | wand_damast_gruen.png | Tapete, nicht genutzt |
| wand_damast_rot | wand | wand_damast_rot.png | Tapete, nicht genutzt |
| mauer | wand | mauer.png | Standard im Grundriss |
| wand_quader | wand | aussen_quader.png (gleiche Datei wie aussen_quader) | im Spiel (Kuriositätenladen, Innenseite der Vorderwand über `wand_vorn`) |
| fenster | fenster | fenster.png | Standard im Grundriss |
| rasen | gelaende | rasen.png | Standard im Grundriss (außen) |

| aussen_backstein | aussen | aussen_backstein.png | im Spiel (Kiosk) |
| aussen_quader | aussen | aussen_quader.png | im Spiel (Juwelier) |
| aussen_putz | aussen | aussen_putz.png | im Spiel (Kuriositätenladen) |
| aussen_naturstein | aussen | aussen_naturstein.png | im Spiel (Museum) |

Lizenz der ambientCG-Kacheln: `assets/tiles/LIZENZ_ambientcg.txt` (CC0).

Hinweis: Der Kuriositätenladen hat keine Kopfstein-Kachel; dort steht bis dahin Außenputz.
