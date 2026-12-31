# 3D-Figur nach Vorlage und Laufanimation

Baut eine Figur aus ihrem Porträt und den vier Ansichten, prüft sie gegen die Vorlagen und rendert einen Gehzyklus. Stand: Greta. Das Ergebnis ist noch nicht ins Spiel eingebaut.

## Voraussetzungen
| Werkzeug | Wofür |
|---|---|
| Blender 5.3 (ohne Oberfläche, Cycles auf CPU) | Bauen, Posen, Rendern |
| MPFB 2.0.18 (GPL), Asset-Paket `makehuman_system_assets` (CC0) | Grundkörper, Skelett, Haut, Augen, Schuhe |
| Python 3 mit `numpy`, `opencv-python-headless`, `pillow` | Vorlagen auswerten, Vergleichsbilder, GIF |
| Optional: `face_detection_yunet_2023mar.onnx` und `face_recognition_sface_2021dec.onnx` (huggingface.co/opencv, Apache-2.0) | Wiedererkennung prüfen |

MPFB und das Paket gibt es unter static.makehumancommunity.org. Beides in einem eigenen Blender-Ordner installieren und diesen als `BLENDER_USER_RESOURCES` angeben. Die Erkennungsmodelle nach `$FIGUR_ARBEIT/erkennung/` legen. Keine dieser Dateien gehört ins Repo.

## Aufruf

```bash
FIGUR_ARBEIT=/pfad/arbeit BLENDER_USER_RESOURCES=/pfad/blender-mpfb tools/figur/baue_alles.sh
```

Dauer etwa 10 Minuten auf der CPU. Im Arbeitsordner entstehen `greta_laeuft.gif`, `vergleich.png`, `lauf_streifen.png`, `figur.blend` und die Einzelbilder. Vor dem Beurteilen `vorlage/kontrolle_*.png` ansehen.

## Ablauf
| Datei | Schritt |
|---|---|
| `vorlagen.py` | Haare und Person freistellen (GrabCut), Haarrichtung, Haut- und Strickbild |
| `baue.py` | ruft in Blender die `schritt_*.py` der Reihe nach auf |
| `schritt_koerper.py` | Körper, Kleidung, Skelett |
| `schritt_kopfform.py` | Kopf oben schmaler |
| `schritt_gesicht.py` | Porträtkamera anpassen, Kopf auf die Gesichtspunkte ziehen, Porträt aufbringen |
| `schritt_kragen.py` | Rollkragen |
| `schritt_frisur.py` | Haarkörper aus den Ansichten: Gesicht frei, hinten und seitlich auf die Vorlage begrenzt |
| `schritt_straehnen.py` | Strähnen entlang der gemessenen Haarrichtung |
| `schritt_aufnahme.py` | Kamera und Licht |
| `schritt_stand.py` | Schultern auf Vorlagenbreite, Haare ans Skelett, Prüfkörper |
| `schritt_pruefung.py` | Pixelvergleich, Gesicht frei, Ansichtsbilder |
| `lauf.py` | Gehzyklus: `pruefen` oder `bilder` |
| `film.py`, `vergleichsbild.py` | GIF, Bildstreifen, Vergleich mit der Vorlage |
| `breiten.py`, `erkennen.py` | Breite gegen Vorlage, Wiedererkennung |

## Gehzyklus
- Ein Zyklus = 1,4 m (zwei Schritte, wie `SCHRITT_M = 0.7` im Spiel), Standanteil 60 %
- Füße vom Boden her geführt (Ferse, flach, Ballen), Beine per Zwei-Knochen-Lösung
- Becken wippt und pendelt, Rumpf dreht gegen, Arme gegengleich, Finger locker gekrümmt
- Sohlenhöhe aus dem sichtbaren Schuh, nicht aus dem Fußknochen
- 24 Bilder je Zyklus und Blickwinkel

## Prüfungen
| Prüfung | Ziel | Greta |
|---|---|---|
| Wiedererkennung | Figur an erster Stelle, über 0,36 | 0,54 bis 0,69 |
| Gesicht frei von Haaren, 5 Winkel | 100 % | 100 % |
| Breite gegen Vorlage, Schultern bis Taille | höchstens 3 % Abweichung | erfüllt |
| Fußrutschen je Bild | unter 2 mm | im Mittel 0,4 mm |
| Sohle zum Boden | höchstens 5 mm | 5 mm |

## Gelernt
- Erst messen, dann zeigen.
- Haare als eine Masse wirken wie ein Hut: Strähnen sind nötig.
- Porträt und Ansichten widersprechen sich bei den Haaren: hinten und seitlich gelten die Ansichten.
- Nur den Fußknochen zu drehen kippt die Sohle: die Fußlage vollständig setzen.
- Arme aus der Grundhaltung nur zu drehen ergibt steife Hände: jedem Armteil eine Richtung geben.

## Neue Figur
`figur_greta.py` enthält alles, was nur Greta betrifft (Umrisse, Gesichtspunkte, Farben, Maße). Für die nächste Figur braucht es eine eigene Datei dieser Art. Frisur- und Kleidungsschritte sind auf Gretas Bob, Rollkragenpullover und Hose zugeschnitten und müssen für andere Figuren angepasst werden.

## Bekannte Mängel
Wellige Hosenbeine an Knie und Wade, gezackter Haaransatz, Pullover ohne feine Strickstruktur. Für Echtzeit-3D ist das Modell zu schwer, gedacht ist es für vorab gerenderte Bilder.
