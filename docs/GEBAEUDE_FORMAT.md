# Gebäudeformat

Diese Datei wird aus `daten/schema/*.schema.json` erzeugt (`tools/schema_doku.py`). Nicht von Hand ändern, sondern das Schema anpassen und die Doku neu erzeugen.

Die Dateien werden mit `tools/schema_pruefen.py` gegen das Schema geprüft.

## Ziel: Eintrag in daten/ziele.json

Die Daten eines Ziels, die nicht im Grundriss stehen: Ort auf der Stadtkarte, Wache, Polizei, Preis und Texte. Der Grundriss liegt in gebaeude/<id>.json, das gebaeude.schema.json beschreibt.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `bedarf` | Objekt | ja | Mindestwerte der Fähigkeiten für dieses Ziel, mit Begründung. Die Schlüssel sind die Fähigkeiten. |
| `boden_helligkeit` | Zahl (ab 0) | nein | Helligkeit des Innenbodens. 1 ist Standard. Holzdielen brauchen mehr Licht. |
| `desc` | Text | ja | Textschlüssel der Beschreibung. |
| `dialog` | Text | ja | Textschlüssel des Einstiegsdialogs mit der Ansprechperson. |
| `escape_km` | Zahl (ab 0) | ja | Fluchtweg in Kilometern. |
| `facts` | Liste von Listen | ja | Fakten zum Gebäude im Stadtplan: je ein Paar [Name, Textschlüssel]. |
| `guard_rate` | Zahl (ab 0) | ja | Wachrate (Original GRate). Bestimmt das Tempo der Polizei. |
| `guards` | Liste von Einträgen, siehe Abschnitt „Wache“ | ja | Wachen im Gebäude. Eine leere Liste heißt: keine Wache. |
| `hauptweg` | Liste von Texten | nein | Türen, die die Streife bis zum Schließen schützen (Haupteingang und Schwachstelle). |
| `id` | Text | ja | ID des Gebäudes. Gleich dem Schlüssel in daten/ziele.json und dem Dateinamen gebaeude/<id>.json. |
| `info` | Text | ja | Textschlüssel der Kurzinfo im Stadtplan. |
| `karte` | Liste aus 2 Zahlen | nein | Ort auf dem Stadtplan als Anteile [Breite, Höhe] zwischen 0 und 1. Pflicht für jedes Gebäude der Reihenfolge ORDER in scripts/data.gd; das Prüfgebäude hat keinen Ort. |
| `karte_tuer` | Text | nein | ID der Tür, die die Eintrittskarte des Informanten öffnet, ohne Alarm auszulösen. Der Einstieg ist sonst nur über eine Schwachstelle möglich. |
| `max_volume` | Zahl (ab 0) | ja | Lautstärke-Grenze. Übersteigt der Lärm der Crew sie, löst das Alarm aus. |
| `name` | Text | ja | Textschlüssel des Namens. |
| `panel` | Objekt, siehe Abschnitt „Alarmpanel“ | nein | Alarmanlage. Fehlt dieser Eintrag, hat das Gebäude keine Alarmanlage. |
| `price_intel` | ganze Zahl (ab 0) | ja | Preis der Information über das Gebäude im Stadtplan (Euro). |
| `sprecher` | Text | ja | ID der Ansprechperson (Liste SPRECHER in scripts/data.gd). |
| `vorplatz_ab` | ganze Zahl | nein | Ab dieser Kartenzeile des Erdgeschosses beginnt der Vorplatz mit dem Belag "vorplatz". |

### Bedarf

Mindestwert einer Fähigkeit mit Begründung.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `grund` | Text | ja | Textschlüssel der Begründung. |
| `wert` | Zahl (ab 0, bis 100) | ja | Mindestwert der Fähigkeit, 0 bis 100. |

### Alarmpanel

Die Alarmanlage des Gebäudes. Der Einbrecher muss sie überwinden, sonst löst sie aus.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `cplx` | Zahl | ja | Schwierigkeit bei Technik und Elektronik. |
| `id` | Text | ja | ID des Alarmpanels (Beute-ID im Gebäude). |
| `pos` | Liste aus 2 Zahlen | ja | Feld des Panels [x, y]. |
| `res` | Zahl | ja | Widerstand gegen Kraft und Werkzeuge. |

### Wache

Eine Wache im Gebäude: Figur mit Route, Sicht, Gehör und Reaktion.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `bild` | Text | ja | Bildschlüssel der Figur (Wache im Gebäude). |
| `dwell` | Zahl (ab 0) | ja | Verweildauer in Sekunden an einem Haltepunkt der Route. |
| `effizienz` | Zahl (ab 0) | ja | Effizienz der Wache (1 = Standard). |
| `hearing` | Zahl (ab 0) | ja | Hörweite in Feldern. |
| `id` | Text | ja | ID der Wache. |
| `kampf` | Zahl (ab 0, bis 100) | ja | Kampfkraft 0 bis 100. Bestimmt die Chance, eine Wache zu überwinden. |
| `name` | Text | ja | Textschlüssel des Namens. |
| `reaction` | Zahl (ab 0) | ja | Reaktionszeit in Sekunden, bis die Wache auf einen Reiz reagiert. |
| `route` | Liste von Rechtecken oder Feldern aus 2 Zahlen | ja | Patrouillenroute als Liste von Feldern [x, y]. Die Wache läuft sie in Schleife ab. |
| `start` | Liste aus 2 Zahlen | ja | Startfeld [x, y]. |
| `type` | Text, einer aus: `INDOOR` | ja | Art der Wache. Bisher nur INDOOR (im Gebäude). |
| `vision` | Zahl (ab 0) | ja | Sichtweite in Feldern. |

## Gebäude: gebaeude/<id>.json

Grundriss und Einrichtung eines Gebäudes. Die Datei enthält nur Angaben zum Ort; Werte und Texte stehen in daten/ und scripts/texte.gd. Gebäude verweisen nur über IDs auf Gegenstände, Möbel und Oberflächen.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `bild_unter` | Schlüssel → Text | nein | Beute, die flach auf einer Möbelplatte liegt: Beute-ID als Schlüssel, Möbeltyp als Wert. |
| `deko` | Liste von Einträgen, siehe Abschnitt „Dekoobjekt“ | ja | Einrichtung ohne Beute, siehe Dekoobjekt. |
| `doors` | Liste von Einträgen, siehe Abschnitt „Tür“ | ja | Türen und Fenster. |
| `fine` | Objekt | ja | Feinraster für Wege und Wände: Größe in Unterfeldern und Zeichnung. |
| `floors` | Liste von Einträgen, siehe Abschnitt „Etage“ | nein | Etagen. Fehlt die Angabe, gibt es nur einen Grundriss. |
| `gesichert` | Liste von Texten | nein | Alarmkontakte: Türen und Vitrinen-IDs, die die Anlage sichert. |
| `lichter` | Liste von Einträgen, siehe Abschnitt „Licht“ | nein | Warme Lichtinseln im Erdgeschoss. |
| `loot` | Liste von Einträgen, siehe Abschnitt „Beute“ | ja | Beute und Behälter im Gebäude. Leer-Einträge sind Deko ohne Wert. |
| `map` | Liste von Texten | ja | Grundriss zeilenweise. Ein Zeichen je Feld. Die Zeichen stehen in LEGENDE_ZEICHEN (gebaeude_editor.gd) und CODES (gebaeude_moebel.gd). |
| `modellwahl` | Schlüssel → Liste von Texten | nein | Möbelarten, für die dieses Gebäude andere Modelle aus daten/moebel.json zeigt, mehrere reihum, z. B. regal: [regal_keramik, regal_buecher]. |
| `moebel` | Liste | nein | Möbelstücke, die der Editor gesetzt hat: Kachel, linkes oberes Feld, Grundfläche und Blickrichtung. Ohne blick folgt das Möbel den Wänden. |
| `oberflaeche` | Objekt | ja | Oberflächen des Gebäudes: Boden, Wand, Außenwand und Vorplatz. Die IDs stehen in daten/oberflaechen.json. |
| `points` | Schlüssel → Liste aus 2 Zahlen | ja | Benannte Punkte des Gebäudes, je [x, y]. Der Eingang, der Fluchtwagen und die Punkte der Spielregeln müssen vorhanden sein. |
| `rooms` | Liste von Einträgen, siehe Abschnitt „Raum“ | ja | Namen der Räume. |
| `scheinwerfer` | Liste von Rechtecken oder Feldern aus 2 Zahlen | nein | Felder [x, y] der Scheinwerfer, die bei Alarm leuchten. |
| `sensors` | Liste von Einträgen, siehe Abschnitt „Sensor“ | ja | Sensoren der Alarmanlage. |
| `sirene` | Liste aus 2 Zahlen | nein | Feld [x, y] der Sirene auf dem Dach. |
| `treppen` | Liste von Rechtecken oder Feldern aus 4 Zahlen | nein | Treppen als Rechtecke [x1, y1, x2, y2] je Etage. |
| `version` | ganze Zahl (ab 1) | ja | Gebäudeformat. Aktuell 2 (Möbel mit Grundfläche). Dateien ohne Angabe gelten als Format 1. |
| `vitrinen_lang` | Liste von Rechtecken oder Feldern aus 4 Zahlen | nein | Rechtecke langer Vitrinen in Unterfeldern. |
| `vorplatz_rechtecke` | Liste von Rechtecken oder Feldern aus 4 Zahlen | nein | Rechtecke des Gehwegs vor dem Gebäude, in Unterfeldern. |

### Beute

Ein Gegenstand im Gebäude. Mit leer: true ist es Deko ohne Wert.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `bild` | Text | nein | Bilddatei der Darstellung. |
| `breite` | Zahl (ab 0) | nein | Breite des Bildes im Raum in Metern. |
| `id` | Text | ja | ID des Gegenstands (Schlüssel in daten/gegenstaende.json). |
| `kat` | Text, einer aus: `bargeld`, `deko`, `kunst`, `metall`, `schmuck` | ja | Kategorie des Gegenstands. |
| `leer` | ja oder nein | nein | Deko ohne Wert, nicht mitnehmbar. |
| `open` | ja oder nein | nein | Ob der Behälter (Vitrine, Tresor, Kasse) zu Beginn offen ist. |
| `parts` | Liste von Listen | nein | Teile der Beute als Paare [Textschlüssel, Wert] (für Sammlungen). |
| `pos` | Liste aus 2 Zahlen | ja | Feld [x, y]. |
| `value` | Zahl (ab 0) | ja | Wert in Euro. |
| `wall` | ja oder nein | nein | Wandobjekt (Bild, Gemälde). |
| `weight` | Zahl (ab 0) | ja | Gewicht in kg. |

### Dekoobjekt

Einrichtung ohne Beute. Liegt auf einem Feld, blockiert Wege und ist nur zur Ansicht.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `bild` | Text | nein | Bilddatei für ein Wandbild. |
| `blick` | Text, einer aus: `nord`, `ost`, `sued`, `west` | nein | Blickrichtung des Möbels. |
| `kind` | Text, einer aus: `bild`, `buestensockel`, `fass`, `hocker_holz`, `karteischrank`, `karton`, `kiosk_bonbons`, `kiosk_getraenkekisten`, `kiosk_kuehltheke`, `kiosk_lottostand`, `kiosk_schild_getraenke`, `kiosk_schild_zeitung`, `kiosk_pinnwand`, `kiosk_tabakregal`, `kiosk_warenregal`, `kiosk_zeitungsstapel`, `kiste_brand`, `kiste_stapel`, `koffer`, `lampe_banker`, `lampe_industrie`, `lampe_steh`, `lampe_schreibtisch`, `lampentisch`, `ledersessel`, `leiter`, `pferdesockel`, `pflanze`, `regal_buecher`, `regal_keramik`, `regal_messing`, `rundtisch`, `sackkarre`, `schachtisch`, `schiffstisch`, `sessel`, `sessel_barock`, `sessel_gruen`, `spiegel`, `standuhr`, `stuhl`, `teppich`, `teppich_laeufer`, `teppich_rahmen_blau`, `teppich_rahmen_braun`, `teppich_rahmen_gruen`, `teppich_rahmen_ocker`, `teppich_rahmen_rot`, `tisch`, `tisch_buero`, `uhr_buero` | ja | Art des Objekts. |
| `rect` | Liste aus 4 Zahlen | ja | Fläche [x1, y1, x2, y2] in Unterfeldern (1 Feld = 16 Unterfelder). |

### Etage

Eine Etage: Kartenzeilen von bis (ohne Ende).

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `id` | Text, einer aus: `eg`, `og` | ja | ID der Etage (eg, og). |
| `name` | Text, einer aus: `EG`, `OG` | ja | Anzeigename der Etage. |
| `rows` | Liste | ja | Kartenzeilen [von, bis] der Etage. |

### Licht

Warme Lichtinsel im Erdgeschoss, ohne Schatten.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `energie` | Zahl (ab 0) | ja | Helligkeit. |
| `feld` | Liste aus 2 Zahlen | ja | Feld [x, y] der Lampe. |
| `hoehe` | Zahl (ab 0) | ja | Höhe über dem Boden in Metern. |
| `reichweite` | Zahl (ab 0) | ja | Reichweite in Metern. |

### Raum

Name eines Raums im Grundriss.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `name` | Text | ja | Textschlüssel des Raumnamens. |
| `pos` | Liste aus 2 Zahlen | ja | Feld [x, y], an dem der Name steht. |

### Sensor

Geräuchsensor der Alarmanlage. Über dem Schwellwert löst er Alarm aus.

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `name` | Text | ja | Textschlüssel des Namens. |
| `pos` | Liste aus 2 Zahlen | ja | Feld [x, y]. |
| `threshold` | Zahl | ja | Schwellwert für den Alarm. |
| `verzoegerung` | Zahl (ab 0) | ja | Verzögerung in Sekunden, bis der Alarm auslöst. |

### Tür

Eine Tür oder ein Fenster. Fenster haben kind "glas".

| Schlüssel | Typ | Pflicht | Beschreibung |
| --- | --- | --- | --- |
| `cplx` | Zahl | ja | Schwierigkeit bei Technik und Elektronik. |
| `id` | Text | ja | ID der Tür. Muss eindeutig im Gebäude sein. |
| `kind` | Text, einer aus: `glas`, `stahl`, `tuer` | nein | Material: "tuer" (Holztür, Standard), "glas" (Fenster oder Glastür) oder "stahl" (Stahltür). |
| `locked` | ja oder nein | ja | Ob die Tür zu Beginn verschlossen ist. |
| `pos` | Liste aus 2 Zahlen | ja | Feld [x, y]. |
| `res` | Zahl | ja | Widerstand gegen Kraft und Werkzeuge. |
| `stil` | Text, einer aus: `haus` | nein | Türstil für die 3D-Darstellung. "haus" ist die Haustür. |
