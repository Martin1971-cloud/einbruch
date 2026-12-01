# Raumregeln für Grundrisse und Einrichtung

Stand: Entwurf zur Freigabe. Diese Regeln gelten für alle Gebäude, Etagen und Objekte.
Wenn eine Regel und ein bestehender Grundriss sich widersprechen, gewinnt die Regel. Der Grundriss wird angepasst.

## 1. Raster

- **1 Feld = 1 m.** Alle Maße in Feldern oder ganzen Metern.
- **Logik nur in ganzen Feldern.** Objekte, Wände, Türen, Wege und Abstände liegen auf dem Feldraster. Keine halben Felder, keine Abstände wie 0,5 oder 0,75.
- **Bewegung und Sicht** arbeiten intern in Unterfeldern (16 je Feld). Das ist Technik, keine Gestaltungsvorgabe: Die Figuren gleiten, die Sichtlinien sind genau. Die Daten der Gebäude bleiben in ganzen Feldern.
- **Wände** sind volle Felder, 1 m dick. Ein Raum hat ganzzahlige Innenmaße. Die Darstellung darf die Wand optisch dünner zeichnen, die Logik bleibt bei 1 Feld.
- **Türen** sind genau 1 Feld breit und sitzen auf einer Feldgrenze.

## 2. Objekte

- **Stellfläche ganzzahlig:** 1×1, 1×2, 1×3, 2×2 Felder, in beide Richtungen drehbar. Ein Tisch ist 2×1, ein Regal 1×2, eine Theke 1×3, ein Tresor 2×2.
- **Höhenstufen:**
  - niedrig: Boden, Kiste, Stuhl, Zeitungsständer, Blumentopf,
  - mittel: Tisch, Theke, Vitrine, Schreibtisch,
  - hoch: Regal, Schrank, Tresor, Wand mit Bild.
  Die Stufe bestimmt, ob ein Objekt die Sicht verdeckt.
- **Fahrzeuge und alles mit Rädern** stehen auf dem Boden. Die Bildfläche endet an der Bodenlinie.
- **Objekte stehen an einer Wand oder frei im Raum.** Nie in einer Wand, nie halb darin.

## 3. Abstände (immer in ganzen Feldern)

- **Gehweg:** mindestens 1 Feld frei, damit eine Person durchgeht.
- **Bedienstelle** (Tür, Vitrine, Kasse, Tresor, Alarmpanel): 1 Feld frei davor, von der Bedienseite aus.
- **Objekt zu Objekt:** 0 Felder (Anlehnen) oder mindestens 1 Feld. Keine Zwischenwerte.
- **Objekt zu Wand:** 0 Felder (an der Wand) oder mindestens 1 Feld.
- **Person:** belegt 1 Feld.

## 4. Wege

- Vom Eingang und vom Fluchtwagen aus erreicht man jede Bedienstelle über freie Felder.
- Jedes Ziel hat mindestens zwei voneinander unabhängige Wege, damit ein Objekt nicht das Ziel abschneidet.
- Ein Weg führt nie durch ein Objekt oder eine Wand.

## 5. Sicht

- Keine Figur steht dauerhaft hinter einer Wand, die sie von der Kamera aus verdeckt.
- Vordere Wände (zur Kamera) sind niedrig, hintere hoch.
- Verdeckt eine Wand oder ein hohes Objekt eine Figur, bekommt die Figur eine Umrisslinie, damit sie lesbar bleibt.
- Beute und Bedienstellen sind nie vollständig verdeckt.

## 6. Organische Einrichtung

- **Gruppen statt Einzelstücke:** Tisch mit Stühlen, Regal mit Vitrine, Theke mit Kasse und Hocker. Eine Gruppe belegt ganze Felder.
- **Zonen:** Ein Raum hat Zonen mit eigener Funktion (Empfang, Arbeitsbereich, Lager, Ausstellung). Jede Zone hat ein eigenes Ordnungsprinzip.
- **Beute und Dekoration gemischt:** keine Beute in einer leeren Ecke und die Dekoration an der anderen Seite. Beute liegt in den Gruppen, Dekoration füllt die Lücken.
- **Unregelmäßigkeit ohne Regelbruch:** Nischen, versetzte Wände, Eckausschnitte, alles auf dem Raster.
- **Nur die Darstellung darf versetzt sein:** Sprites bekommen einen Versatz von höchstens einem Achtel Feld und eine leichte Drehung. Die Logik bleibt unverändert.

## 6a. Sichtprüfung

Bild- und Gefühlsfragen (organisch, durchdacht, nicht zufällig) prüft jemand am Bild, nicht der Test. Dazu gehört eine kurze Sichtprüfung der Grundrisse und der 3D-Ansicht vor jeder Freigabe.

## 7. Prüfungen

Die folgenden Regeln prüfen Tests. Die vorhandenen Tests werden auf diese Regeln angepasst:

| Regel | Test (vorhanden oder neu) |
|---|---|
| Ganzzahlige Felder, Wände auf Feldgrenzen | `test_bezuege.gd` (Erweiterung) |
| Dekoration: Anlaufseite frei, Nachbarn frei | `test_deko_abstand.gd` |
| Überlappung und Wand im Grundriss | `test_ueberlappung_2d.gd` |
| Überlappung im 3D-Körper | `test_ueberlappung_3d.gd` |
| Wege zu jedem Ziel, zwei unabhängige Wege | `test_weg_tuer.gd` / neu |
| Bedienstelle mit Freiraum | neu |
| Gehweg mindestens 1 Feld | neu |
| Stellfläche und Höhenstufe je Objekt | neu |
| Sicht: keine Figur hinter hoher Wand | neu (nach Höhenstufen) |

## 8. Offene Punkte

- Die Höhenstufen gelten zunächst nur für Verdeckung. Sie bestimmen nicht, wie hoch ein Objekt im Bild erscheint.
- Die Stellflächen aller bestehenden Objekte müssen einmal erfasst werden.
- Dieser Entwurf ist noch nicht freigegeben. Bis zur Freigabe ändern wir keine Grundrisse.
