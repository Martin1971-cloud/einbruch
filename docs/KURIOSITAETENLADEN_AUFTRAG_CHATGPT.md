# Auftrag für ChatGPT: Sessel, Teppich, Kiste (Kuriositätenladen)

Zweck: Grafiken im Stil der vorhandenen Stühle und Regale, für den Kuriositätenladen im Spiel.

## Vorgehen

1. In ChatGPT die Datei `godot/assets/objekte/einrichtung/stuhl_nord_kurio.png` hochladen. Sie dient als Stilvorlage.
2. Den Prompt unten für jedes Objekt einzeln verwenden. Den Stuhl-Upload dazu lassen.
3. Ergebnis als PNG mit transparentem Hintergrund speichern, Dateiname wie unten angegeben.
4. Die Dateien an mich geben. Ich prüfe Größe, Transparenz und Stil im Spiel.

## Gemeinsamer Stil (in jedem Prompt enthalten)

Gemalte Spielgrafik, klare dunkle Konturen, warme Farben, 1930er-Jahre-Antikstil, dunkles Nussholz, Messing- und Golddetails, dunkelroter Samt, gedämpfte Farben. Keine Fotorealistik, kein Hintergrund, kein Schatten auf dem Boden, Blickwinkel schräg von oben (55 Grad über dem Boden, wie die Spielkamera, execution_grund.gd CAM_NEIGUNG), gleiche Helligkeit und Strichstärke wie die Vorlage.

## 1. Sessel (vier Ansichten)

Dateinamen: `sessel_nord.png`, `sessel_ost.png`, `sessel_sued.png`, `sessel_west.png`. Jede Richtung bezeichnet die Blickrichtung des Sessels, wie beim Stuhl.

Prompt (englisch, für jede Richtung ändern):

> Painted game sprite of a 1930s antique armchair with dark walnut frame, dark red velvet upholstery, brass buttons and gold details, clear dark outlines, warm muted colours, transparent background, no shadow on the ground, viewed from above at about 55 degrees, as a game camera looks down, facing [NORTH/SOUTH/EAST/WEST], matching the style of the attached chair sprite. Square-ish composition, the armchair fills the image, no text.

## 2. Teppich (flach, von oben)

Dateiname: `teppich.png`. Größe: zwei Felder breit, ein Feld tief, also im Verhältnis 2 : 1.

Prompt:

> Painted game sprite of an antique 1930s oriental-style rug seen straight from above, dark red and deep gold pattern with a dark border, worn edges, clear dark outlines, warm muted colours, transparent background outside the rug, matching the style of the attached chair sprite. Aspect ratio 2:1, no text.

## 3. Kiste (ein Feld)

Dateiname: `kiste.png` ist schon vorhanden. Neue Version: `kiste_kurio.png`.

Prompt:

> Painted game sprite of an old wooden crate with iron corner bands and a brass latch, dark walnut wood, worn edges, clear dark outlines, warm muted colours, transparent background, no shadow on the ground, viewed from above at about 55 degrees, as a game camera looks down, matching the style of the attached chair sprite. Square composition, the crate fills the image, no text.

## Bildgröße

Quadratisch oder 2 : 1, mindestens 512 Pixel an der längsten Seite. Die Größe ist für die Prüfung wichtig, nicht die genaue Pixelzahl.

## Offen

- Ob ChatGPT die Transparenz liefert. Falls nicht, wird der Hintergrund nachträglich entfernt.
- Ob die vier Sessel-Richtungen zusammenpassen. Das prüfe ich nach Eingang.

## 5. Vitrine (vier Ansichten, je Korpus und Deckel)

Dateinamen: `vitrine_korpus_nord.png`, `vitrine_korpus_ost.png`, `vitrine_korpus_sued.png`, `vitrine_korpus_west.png` und dieselben vier mit `vitrine_deckel_`. Die Richtung ist die Seite, zu der die Glasfront zeigt. Korpus und Deckel müssen in jeder Richtung genau gleich groß und gleich ausgerichtet sein, sonst sitzt der Deckel nicht auf dem Korpus.

Prompt Korpus (englisch, für jede Richtung ändern):

> Painted game sprite of an antique 1930s display cabinet (vitrine) with dark walnut frame and base, dark red velvet inside, brass corners and gold details, the glass front facing [NORTH/SOUTH/EAST/WEST], clear dark outlines, warm muted colours, transparent background, no shadow on the ground, viewed from above at about 55 degrees, matching the style of the attached chair sprite. Square-ish composition, the cabinet fills the image, no glass lid, no text.

Prompt Deckel: wie oben, aber nur der Glasdeckel als Bild auf transparentem Grund, gleiche Schrägansicht und gleiche Bildgröße wie der Korpus, mit feinem Messingrand, leicht getönt.

Vorlage: `godot/assets/objekte/einrichtung/stuhl_nord_kurio.png` hochladen wie bei den anderen Objekten.
