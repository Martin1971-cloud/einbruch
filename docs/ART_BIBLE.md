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
| Pilot Beute (Gold) | `docs/PILOT_GOLDRING_ICON_256.png`, `docs/PILOT_GOLDRING_3D.png` | Goldring mit Rubin, Ø innen 2 cm, Blattgold poliert, warmes Akzentlicht. Gerendert in Blender aus eigener Geometrie |
| Pilot Möbel/Rahmen | `docs/PILOT_GEMAELDERAHMEN_ICON_256.png`, `docs/PILOT_GEMAELDERAHMEN_3D.png` | Gemälderahmen 40 × 30 cm, Blattgold satiniert, Landschaftsbild als prozedurale Platzhalter-Textur, warmes Akzentlicht |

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
  Schmuckanhänger: 2,5 cm (festgelegt, Abschnitt 4c).

## 4. Materialien

- **Böden und Wände** kommen aus `daten/oberflaechen.json` mit je einer Kachel in `assets/tiles/`.
  Kacheln wiederholen sich, deshalb muss jede Kante zur nächsten passen.
- **Möbel** sind PBR: Farbe, Normal, Metall/Rauheit. Rauheit liegt bei Holz und Stoff eher im mittleren Bereich,
  bei Metall niedrig, bei Glas und Edelsteinen sehr niedrig.
- **Metall (Silber, Messing, Gold)** hat hohe Metallwirkung und niedrige bis mittlere Rauheit.

### 4a. Edelmetall-Werte (Vorschlag, Stand Vorlage)

Die Farbwerte sind Gestaltungsvorgaben für Icons und Vorschau, keine vollständigen Materialdefinitionen.

| Material | Schatten | Grundfarbe | Helle Reflexion | Spitzenreflex | Metallizität | Rauheit poliert / gealtert |
|---|---|---|---|---|---|---|
| Gold | `#80551F` | `#C49A42` | `#E5C36D` | `#F8E7AD` | 1,0 | 0,15–0,30 / 0,35–0,55 |
| Silber | `#55585B` | `#AEB3B6` | `#D9DEE0` | `#F5F7F7` | 1,0 | 0,15–0,30 / 0,35–0,60 |

- Gold wirkt warm, Silber neutral bis leicht kühl. Die Farbe kommt aus Licht und Umgebung, nicht aus einer einfachen gelben oder grauen Grundfarbe.
- Vertiefungen, Kanten und Flächen eines Edelmetallobjekts reagieren unterschiedlich auf Licht. Ein Objekt ist nie überall gleich hell.

### 4b. Materialgruppen der Edelmetalle und Hölzer (Vorschlag)

- Ein zentrales Materialsystem in Godot: `Metals/Gold_Poliert`, `Gold_Gealtert`, `Silber_Poliert`, `Silber_Gealtert`, `Messing_Gealtert`, `Holz/Nussholz`, `Holz/Eiche`, `Stoff/Samt_Bordeaux`, `Leder/Braun`, `Stein/Marmor_Weiss`, `Glas/Klar`.
- Gleiche Materialien sehen in jedem Gebäude gleich aus, egal ob auf dem Tisch, in der Vitrine oder im Inventar.

### 4c. Beuteobjekte (festgelegt)

- Jedes Beuteobjekt hat drei Zustände: **neu**, **gebraucht**, **antik**. Die Geometrie bleibt gleich, Material, Rauheit, Kratzer und Patina wechseln.
- Typische Objekte: Goldring mit Stein, Schmuckanhänger, antike Münze, Statuette (Bronze oder vergoldetes Metall), Bilderrahmen mit Blattgold.

| Objekt | Maß (Vorschlag) |
|---|---|
| Ring | Ø innen 2 cm, Ringbreite 0,3–0,8 cm |
| Schmuckanhänger | 2,5 × 1,5 cm (klein 1,5 cm, auffällig bis 4 cm) |
| Münze | Ø 3 cm, Dicke 0,15–0,3 cm |
| Goldbarren | 10 × 5 × 2 cm |
| Statuette | 25 × 8 × 8 cm (Höhe 20–30 cm) |
| Kleines Gemälde | 40 × 30 cm (30–60 × 20–40 cm) |

- Der Anhänger liegt damit bei **2,5 cm**. Die Kette wird separat modelliert.
- Der Ring ist maßstäblich klein. Im Inventar wird er separat und vergrößert dargestellt, das 3D-Modell bleibt maßstabsgetreu.

### 4d. Stilreferenzen (Materialproben, nicht im Repo)

Sechzehn Vorlagebilder: fünf Beuteobjekte, Gold und Silber (poliert, satiniert), Messing gealtert, Nussholz, Marmor, Messing, Glas, Bordeaux-Samt, Braunleder.
Sie stammen aus einer generierten Vorlage. Die Lizenz ist nicht geklärt, deshalb sind sie nur zur Orientierung gedacht und werden **nicht** als Assets übernommen.

Beim Prüfen dieser Vorlagen fiel auf: Einige Bilder zeigen am Rand Fragmente von Nachbarobjekten (u. a. Goldring, Schmuckanhänger, Gemälderahmen). Vor einer Nutzung als Vorlage prüfen.

Quellen für Assets (ungeprüft, je Asset die Lizenzseite lesen):
- Poly Haven (CC0): PBR-Metalle, HDRI, 3D-Modelle.
- ambientCG: PBR-Materialien, Lizenz laut eigener Doku prüfen.
- Smithsonian Open Access: nur Objekte mit ausdrücklicher CC0-Kennzeichnung.
- **Edelsteine** sind Glas mit Brechungsindex um 2,4 und sehr niedriger Rauheit.

## 5. Licht

- Hauptlicht kommt aus einer festen Richtung, Schatten sind klar.
- Warme Lichtinseln (Laternen, Lampen) sind lokal, nicht gleichmäßig über die Szene verteilt.
- Keine ausgebrannten Lichter: Helle Flächen behalten Zeichnung.
- Designvorgabe für eine feste Referenzbeleuchtung (Vorschlag, keine physikalische Pflicht): Hauptlicht etwa 4500 K neutral-warm, Akzentlicht etwa 2700 K warm, Umgebung neutral, weiche, aber erkennbare Schatten. Metalle dürfen nicht überstrahlen.
- Festgelegt: lineare Belichtung bleibt. Eine Umstellung auf AgX erfolgt erst, wenn Vorher-Nachher-Bilder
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

- **2026-12-20, Icons Beute (Abgleich mit Abschnitt 1 und 3):** Von 60 Icons in `godot/assets/icons/loot/` weichen fünf in der Größe ab: `geldkassette` (64 px), `perlenkette` (32 px), `portraet` (200 px), `pergamente` (300 × 297 px), `landschaft` (1000 × 700 px). Vorgabe ist 256 px.
- **2026-12-20, Icons Beute:** Viele Icons berühren den Rand auf voller Breite, u. a. `gemaelde`, `gemme`, `dokument`, `hummer`, `kronjuwelen`, `silbergeschirr`, `sparstrumpf`, `tresor`, `vitrine`, `wilde_autogramm`. Vorgabe ist ein Gegenstand mittig. Ob Hintergrund oder Schatten am Rand stehen, ist am Bild noch zu prüfen.
- **2026-12-20, Umsetzung Größen:** Die fünf Icons sind auf 256 × 256 px gebracht. `geldkassette` und `perlenkette` wurden pixelgenau vergrößert, `portraet` gestreckt, `pergamente` und `landschaft` mit transparentem Rand eingepasst. Der Stilbruch bei `geldkassette` und `perlenkette` (Pixelgrafik gegen gemalte Icons) ist offen.
- **2026-12-20, Ersatz Icons:** `hummer`, `sparstrumpf`, `vitrine`, `portraet` und `landschaft` sind durch generierte Bilder ersetzt, 256 × 256 px, transparente Ränder. `hummer`, `sparstrumpf` und `vitrine` sind freigestellt. `portraet` und `landschaft` sind Gemälde mit eigenem Rahmen, deshalb bleibt die Rahmenkante als Umriss. Die Nutzungsrechte der generierten Bilder sind nicht geklärt. Die Dateien liegen nur lokal im Arbeitsbaum.
- **2026-12-20, Goldring:** Das Icon ist 71 % breit und reicht unten bis an den Bildrand. Die Vorgabe Ø 2 cm lässt sich am Icon nicht bestätigen. Sichtprüfung und Zentrierung stehen aus.
- **2026-12-20, Anhänger:** Im Spiel gibt es keinen Gegenstand „Anhänger“. Das Icon `perlenkette` gehört zu einem Gegenstand der Kategorie „klein“ (`daten/gegenstaende.json`). Das Maß 2,5 cm gilt deshalb für künftige Anhänger, nicht für einen bestehenden Gegenstand.
- **2026-12-20, Lizenz:** Poly Haven und ambientCG sind als CC0 bestätigt (offizielle Lizenzseiten). Die Smithsonian-Seite antwortet nach der Freigabe von `www.si.edu` weiterhin mit HTTP 403. Die Lizenz der Smithsonian-Objekte ist deshalb ungeprüft und darf nicht genutzt werden.
