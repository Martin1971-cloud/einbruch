# 3D-Figur nach Vorlage und Laufanimation

Baut eine Figur aus ihrem Porträt und den vier Ansichten, prüft sie gegen die Vorlagen und legt die Spielbilder nach `assets/sprites/` (8 Richtungen: stehen, 24 Gehbilder, arbeiten; 128 × 192). Stand: die ganze Crew (Greta, Otto, Teo, Mira, Ilja, Rosa), Wachen und Polizei.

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
FIGUR=greta FIGUR_ARBEIT=/pfad/arbeit BLENDER_USER_RESOURCES=/pfad/blender-mpfb tools/figur/baue_alles.sh
```

`FIGUR` ist `greta`, `otto`, `teo`, `mira`, `ilja`, `rosa`, `wache`, `wache_chef`, `wache_streife` oder `polizei`. Dauer je Figur etwa 10 bis 15 Minuten auf der CPU. Danach einmal `godot --headless --path . --import`; in den neuen `.import`-Dateien `mipmaps/generate=true` setzen. Im Arbeitsordner entstehen `<name>_laeuft.gif`, `vergleich.png`, `lauf_streifen.png`, `figur.blend` und die Einzelbilder. Vor dem Beurteilen `vorlage/kontrolle_*.png` ansehen.

## Ablauf
Welche Schritte eine Figur braucht, steht in ihrer Datei `figur_<name>.py` (`SCHRITTE`).

| Datei | Schritt | Figur |
|---|---|---|
| `vorlagen.py` | Haare und Person freistellen (GrabCut), Haarrichtung, Haut- und Strickbild, Ansichten für die Projektion | alle |
| `baue.py` | ruft in Blender die `schritt_*.py` der Reihe nach auf | alle |
| `schritt_grund.py`, `schritt_haut.py`, `schritt_kopfform.py` | Körper und Skelett, sichtbare Haut, Kopfbreite | alle |
| `schritt_pulli_hose.py`, `schritt_kragen.py` | Kleidung aus der Körperfläche, Rollkragen | Greta |
| `schritt_anzug.py` | Anzug aus `makehuman_system_assets`, Schultern wie in der Vorlage, Hemd und Krawatte oder Schal erkennen | Otto, Teo, Mira, Ilja, Rosa, Wachen, Polizei |
| `schritt_mantel.py` | Mantelschoß nach den Maßen der Ansichten, geht mit den Beinen mit | Teo, Mira, Ilja, Rosa |
| `schritt_brille.py` | runde Brille als eigener Körper (im Porträt wird die gemalte entfernt) | Teo, Mira |
| `schritt_fliegerbrille.py` | Fliegerbrille auf der Stirn als eigener Körper | Ilja |
| `schritt_schnurrbart.py` | Schnurrbart als eigener Körper | Chefwache |
| `schritt_rang.py` | Uniform umfärben, Schulterklappen, Mützenband (`RANG`) | Chefwache, Streifenwache |
| `schritt_gesicht.py` | Porträtkamera anpassen, Kopf auf die Gesichtspunkte ziehen, Porträt aufbringen | alle |
| `schritt_frisur.py` | Haar oder Mütze mit Haar aus den Ansichten, Gesicht frei; `HAAR_SATT` nimmt Brillenfarben aus dem Haar, `KAPPE` färbt eine Mütze | alle |
| `schritt_straehnen.py` | Strähnen entlang der gemessenen Haarrichtung | Greta |
| `schritt_aufnahme.py`, `schritt_stand.py` | Kamera und Licht, Standhaltung | alle |
| `schritt_projektion.py` | Kleidung und Schuhe bekommen die Farben der vier Ansichten | Otto, Teo, Mira, Ilja, Rosa, Wachen, Polizei |
| `schritt_pruefung.py` | Pixelvergleich, Gesicht frei, Ansichtsbilder | alle |
| `posen.py`, `lauf.py` | Haltungen; `lauf.py` mit `pruefen`, `bilder` oder `spiel` | alle |
| `sprites.py` | Spielbilder mit Kontur nach `assets/sprites/` | alle |
| `film.py`, `vergleichsbild.py`, `breiten.py`, `erkennen.py` | GIF, Vergleich, Breiten, Wiedererkennung | alle |

## Gehzyklus
- Ein Zyklus = 1,4 m (zwei Schritte, wie `SCHRITT_M = 0.7` im Spiel), Standanteil 60 %
- Die Gelenkwinkel folgen den Messwerten einer Ganganalyse (`KNIE`, `HUEFTE` in `posen.py`), als glatte Wellen so angepasst, dass der Standfuß am Boden bleibt
- Füße vom Boden her geführt (Ferse, flach, Ballen), Beine per Zwei-Knochen-Lösung
- Becken wippt und pendelt, Rumpf dreht gegen, Arme gegengleich, Finger locker gekrümmt
- Sohlenhöhe aus dem sichtbaren Schuh, nicht aus dem Fußknochen
- 24 Bilder je Zyklus für die Vorschau, ebenso im Spiel (das Spiel zählt die Dateien)

## Prüfungen
| Prüfung | Ziel | Greta |
|---|---|---|
| Wiedererkennung | Figur an erster Stelle, über 0,36 | 0,54 bis 0,69 |
| Gesicht frei von Haaren, 5 Winkel | 100 % | 100 % |
| Breite gegen Vorlage, Schultern bis Taille | höchstens 3 % Abweichung | erfüllt |
| Fußrutschen je Bild | unter 2 mm | im Mittel 1,5 mm |
| Sohle zum Boden | höchstens 5 mm | 3 mm darunter, bis 12 mm darüber |

## Gelernt
- Erst messen, dann zeigen.
- Haare als eine Masse wirken wie ein Hut: Strähnen sind nötig.
- Porträt und Ansichten widersprechen sich bei den Haaren: hinten und seitlich gelten die Ansichten.
- Nur den Fußknochen zu drehen kippt die Sohle: die Fußlage vollständig setzen.
- Arme aus der Grundhaltung nur zu drehen ergibt steife Hände: jedem Armteil eine Richtung geben.

## Neue Figur
Eine Datei `figur_<name>.py` anlegen: Schritte, Grundkörper, Umrisse von Haar oder Hut in Porträt und Ansichten, Gesichtspunkte, Maße. `figur_otto.py` ist die Vorlage für Figuren mit fertigem Kleidungsstück (Farben kommen aus den Ansichten), `figur_teo.py` zusätzlich für langen Mantel und Brille, `figur_rosa.py` für eine Frau im Mantel mit langem Haar und Mütze, `figur_greta.py` für eigene Kleidung und Strähnen. Frauen mit dem Grundkörper von Greta übernehmen deren Gesichtspunkte am Modell.

`SPIELNAMEN` sind die Namen der Spielbilder, `QUELLE_ANSICHTEN` und `QUELLE_PORTRAIT` die Vorlagen unter `assets/`; ohne eigenes Porträt nimmt `PORTRAIT_AUSSCHNITT` den Kopf der Frontansicht (`figur_wache.py`). Eine Abwandlung übernimmt alles mit `from figur_wache import *` und ändert nur Namen, Schritte und `RANG`. Gesichtspunkte an einem Frontbild des Modells und am Porträt (auf 887 × 887 gebracht) ablesen.

## Bekannte Mängel
Wellige Hosenbeine an Knie und Wade, gezackter Haaransatz, Pullover ohne feine Strickstruktur. Für Echtzeit-3D ist das Modell zu schwer, gedacht ist es für vorab gerenderte Bilder.
