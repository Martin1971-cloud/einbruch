# Art Bible: Look von „Der Einbruch“

Dieses Dokument gilt für alles, was man sieht: Möbel, Böden, Wände, Beute, Deko, Icons und Welt.
Es ist der Maßstab, an dem Entwürfe gemessen werden. Wer etwas Neues baut, liest es vorher. Wer Feedback gibt,
trägt es hier ein, wenn es eine Regel für eine Klasse von Objekten ist.

Ziel ist ein glaubwürdiger, gezeichneter Look. Nicht fotorealistisch, aber mit echter Materialwirkung,
plausiblem Licht und stimmigen Größen.

## 1. Referenzen im Projekt

| Bereich | Referenz | Was sie zeigt |
|---|---|---|
| Konzept Gegenstände | `docs/KURIOSITAETENLADEN_GRAFIKEN.png` | Gemalte Gegenstände mit dunkler Kontur, warme Holztöne, Messing und Gold |
| Icon Beute | `godot/assets/icons/loot/*.png` | 256 px, transparenter Hintergrund, ein Gegenstand mittig, keine Umgebung |
| Welt Stimmung | `godot/assets/art/bg_hafen_nacht.webp` | Nachtstimmung mit warmem Laternenlicht und kühlem Mondlicht |
| Welt Stimmung (Umgebung) | `godot/scripts/screens/execution_welt.gd`, Funktion `_baue_umgebung` | Lineare Belichtung, Glow, ohne Umgebungsverdeckung in Ecken („Cel-Look“) |
| Möbel 3D | `godot/assets/objekte/moebel/*.glb` mit Texturen in 2k | PBR-Materialien (Farbe, Normal, Metall/Rauheit) |
| **Beispielzone (Hauptreferenz)** | `docs/ART_BIBLE_REFERENZ_BEISPIELZONE.png` | Kuriositätenladen in vier Ansichten (2D und 3D, je Erd- und Obergeschoss), Legende der Raumfunktionen, Materialien, Beleuchtung, Gebäudedaten |

Die Beispielzone ist die verbindliche Vorlage für Stil, Maßstab und Aufteilung. Alle Angaben darin gelten, soweit dieses Dokument nichts anderes festlegt.

### 1a. Gebäudedaten aus der Beispielzone

- Außenmaße: 12,00 m × 9,00 m
- Wandstärke außen: 0,30 m
- Raumhöhe Erdgeschoss: 3,60 m
- Raumhöhe Obergeschoss: 3,20 m

### 1b. Raumfunktionen (Legende)

- Verkaufsbereich / Ausstellung (sandfarben)
- Beratung / Sitzbereich (rot)
- Annahme / Lager (grau-grün)
- Büro / Verwaltung (hellblau)
- Werkstatt / Restaurierung (ocker)
- Tresor / Wertlager (violett)

### 1c. Materialgruppen

Nussholz, Eiche, Marmor, Messing, Glas, Samt, Leder, Putz (creme), Parkett (Fischgrät).

### 1d. Beleuchtungsbeispiele

Kronleuchter, Wandleuchte, Tischlampe mit Grünschirm, Vitrinenlicht, Stehlampe, Tageslicht durch Fenster.
Die Lichtfarbe ist warm, die Umgebung dunkel oder kühl.

## 2. Stil in Stichworten

- **Gezeichnet, nicht fotografiert.** Klare Formen, keine Detailflut. Kanten sind eher hart als weich.
- **Warme Akzente auf kühlem Grund.** Laterne und Messing warm, Nacht und Hafen kühl.
- **Gegenstände lesbar auf einen Blick.** Ein Icon muss auch klein erkennbar sein.
- **Keine Umgebung in Icons.** Icons sind freigestellt, ohne Boden, Wand oder Schatten am Rand.

## 3. Maßstab

- Eine Kachel im Grundriss entspricht **1 m × 1 m**. Alle Möbelmaße richten sich danach
  (`MOEBEL_GROESSE` in `scripts/data.gd`, auf ganze Meter gerundet).
- Ein Tisch ist etwa 2 × 2 m, ein Schrank mindestens 1 × 2 m, ein Nachttisch 1 × 1 m.
- Schmuck, Gemmen und Kleinteile sind im Icon groß genug, um erkennbar zu sein, aber in der Welt klein.
  Für Schmuckanhänger ist ein Richtwert von etwa 2 bis 3 cm im Durchmesser ein Vorschlag, noch nicht festgelegt.

## 4. Materialien

- **Böden und Wände** kommen aus `daten/oberflaechen.json` mit je einer Kachel in `assets/tiles/`.
  Kacheln wiederholen sich, deshalb muss jede Kante zur nächsten passen.
- **Möbel** sind PBR: Farbe, Normal, Metall/Rauheit. Rauheit liegt bei Holz und Stoff eher im mittleren Bereich,
  bei Metall niedrig, bei Glas und Edelsteinen sehr niedrig.
- **Metall (Silber, Messing, Gold)** hat hohe Metallwirkung und niedrige bis mittlere Rauheit.
- **Edelsteine** sind Glas mit Brechungsindex um 2,4 und sehr niedriger Rauheit.

## 5. Licht

- Hauptlicht kommt aus einer festen Richtung, Schatten sind klar.
- Warme Lichtinseln (Laternen, Lampen) sind lokal, nicht gleichmäßig über die Szene verteilt.
- Keine ausgebrannten Lichter: Helle Flächen behalten Zeichnung.
- Die Welt nutzt heute lineare Belichtung. Eine Umstellung auf AgX wird erst entschieden, wenn Vorher-Nachher-Bilder
  einen klaren Vorteil zeigen (siehe Kommentar in `_baue_umgebung`).

## 6. Prüfungen für alle Kategorien

Diese Punkte gelten für jeden Gegenstand, unabhängig von der Kategorie:

1. Maßstab passt zur Kategorie (Abschnitt 3).
2. Ursprung liegt auf dem Boden oder an der Wand.
3. Netz ist geschlossen, keine Löcher oder doppelten Flächen.
4. Farben und Rauheit liegen im Rahmen von Abschnitt 4.
5. Verbindungen sind geschlossen: Glieder greifen ineinander, Anhänger hängt am Glied, Griffe sitzen am Körper.
6. Im Vergleich zur Referenz (Abschnitt 1) stimmen Blickwinkel, Farbe und Lichtrichtung.

## 7. Lernprotokoll

Feedback, das für eine Klasse gilt, kommt hier hinein, mit Datum und Begründung.

- *Noch leer.*
