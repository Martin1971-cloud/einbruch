class_name RaumDaten
extends RefCounted
## Rechenlogik des Raumeditors ohne Oberfläche: die DEKO-Liste eines Ziels in scripts/data.gd lesen und
## zurückschreiben, Einrasten, Blickrichtung und Konflikte. Der Editor und tests/test_raum_daten.gd nutzen sie.

const BLICKE := ["sued", "west", "nord", "ost"]
const BLICK_STANDARD := "west"  # wie im Spiel, wenn ein Eintrag keinen Blick nennt
const KINDS_MIT_BLICK := ["stuhl", "sessel"]
const KINDS_AN_DER_WAND := ["bild"]  # hängen an der Mauer und dürfen auf Mauerfeldern liegen
const KINDS_MIT_BEUTE_DRAUF := ["tisch", "rundtisch", "regal"]  # Beute darf auf diesen Stücken liegen
const BLOCKIERT := ["W", "D", "F", "o"]  # Mauer, Tür, Fenster und Außenbereich: dort steht kein Möbel
const SCHRITT_FELD := Sim.SUB  # Möbel rasten auf ganze Felder ein
const SCHRITT_WAND := 4  # Wandbilder rasten auf Viertelfelder ein

## Schrittweite beim Verschieben: ganze Felder für Möbel, feiner für Wandbilder.
static func schritt_fuer(rect: Array) -> int:
	if int(rect[2]) - int(rect[0]) == SCHRITT_FELD and int(rect[3]) - int(rect[1]) == SCHRITT_FELD:
		return SCHRITT_FELD
	return SCHRITT_WAND

## Wert auf das Raster ziehen.
static func einrasten(wert: float, schritt: int) -> int:
	return roundi(wert / schritt) * schritt

## Nächster Blick im Kreis (Sitz und Vorderseite zeigen gemeinsam dorthin).
static func blick_weiter(blick: String) -> String:
	var k := BLICKE.find(blick)
	return BLICKE[(k + 1) % BLICKE.size()]

static func ueberlappt(a: Array, b: Array) -> bool:
	return int(a[0]) < int(b[2]) and int(b[0]) < int(a[2]) and int(a[1]) < int(b[3]) and int(b[1]) < int(a[3])

## Zeilenbereich (Anfang inklusive, Ende exklusive) des DEKO-Listenblocks eines Ziels in der Textdatei.
## Leer (-1, -1), wenn der Block nicht gefunden wird.
static func _listenblock(zeilen: PackedStringArray, ziel: String) -> Vector2i:
	var i := 0
	while i < zeilen.size() and not zeilen[i].begins_with("const DEKO"):
		i += 1
	var start := -1
	for j in range(i, zeilen.size()):
		if zeilen[j].strip_edges().begins_with("\"%s\": [" % ziel):
			start = j + 1
			break
	if start < 0:
		return Vector2i(-1, -1)
	for j in range(start, zeilen.size()):
		if zeilen[j].strip_edges() == "],":
			return Vector2i(start, j)
	return Vector2i(-1, -1)

## Zeilen mit je einem Eintrag ({"kind" ...}) im DEKO-Block eines Ziels.
static func _eintragszeilen(zeilen: PackedStringArray, ziel: String) -> Array:
	var bereich := _listenblock(zeilen, ziel)
	var out := []
	if bereich.x < 0:
		return out
	for j in range(bereich.x, bereich.y):
		if zeilen[j].contains("{\"kind\""):
			out.append(j)
	return out

static func eintrags_anzahl(text: String, ziel: String) -> int:
	return _eintragszeilen(text.split("\n"), ziel).size()

## Schreibt Lage (rect) und, wo vorhanden, Blick der Einträge in die Zeilen des Blocks zurück. Kommentare
## und die übrigen Felder der Zeile bleiben erhalten. Die Anzahl der Einträge muss stimmen, sonst bleibt der Text unverändert.
static func schreibe_deko(text: String, ziel: String, eintraege: Array) -> String:
	var zeilen := text.split("\n")
	var zeilen_nr := _eintragszeilen(zeilen, ziel)
	if zeilen_nr.size() != eintraege.size():
		return text
	var rect_re := RegEx.create_from_string("\"rect\": \\[[^\\]]*\\]")
	var blick_re := RegEx.create_from_string("\"blick\": \"[a-z]+\"")
	for k in range(zeilen_nr.size()):
		var e: Dictionary = eintraege[k]
		var r: Array = e.rect
		var zeile: String = zeilen[zeilen_nr[k]]
		zeile = rect_re.sub(zeile, "\"rect\": [%d, %d, %d, %d]" % [r[0], r[1], r[2], r[3]])
		if e.has("blick"):
			if blick_re.search(zeile):
				zeile = blick_re.sub(zeile, "\"blick\": \"%s\"" % e.blick)
			else:
				# Eintrag ohne Blickfeld: vor der schließenden Klammer des Eintrags einfügen
				var ende := zeile.find("}")
				zeile = zeile.insert(ende, ", \"blick\": \"%s\"" % e.blick)
		zeilen[zeilen_nr[k]] = zeile
	return "\n".join(zeilen)

## Gründe, warum ein Eintrag an seiner Stelle nicht passt (leer, wenn er passt).
static func konflikte(target: Dictionary, eintraege: Array, i: int) -> Array:
	var e: Dictionary = eintraege[i]
	var kind := str(e.kind)
	var r: Array = e.rect
	var gruende := []
	var fein := Sim.fine_spec(target)
	if int(r[0]) < 0 or int(r[1]) < 0 or int(r[2]) > int(fein.w) or int(r[3]) > int(fein.h):
		gruende.append("außerhalb")
	if not KINDS_AN_DER_WAND.has(kind):
		for y in range(int(r[1]), int(r[3])):
			for x in range(int(r[0]), int(r[2])):
				if BLOCKIERT.has(Sim.plan_tile(target, Vector2i(x, y))):
					gruende.append("blockiert")
					break
			if gruende.has("blockiert"):
				break
	for k in range(eintraege.size()):
		if k != i and ueberlappt(r, eintraege[k].rect):
			gruende.append("überschneidet")
			break
	if not KINDS_AN_DER_WAND.has(kind) and not KINDS_MIT_BEUTE_DRAUF.has(kind):
		for l in target.loot:
			var f := Sim._v2i(l.pos)
			var feld := [f.x * Sim.SUB, f.y * Sim.SUB, (f.x + 1) * Sim.SUB, (f.y + 1) * Sim.SUB]
			if ueberlappt(r, feld):
				gruende.append("Beute")
				break
	return gruende
