class_name RaumDaten
extends RefCounted
## Rechenlogik des Raumeditors ohne Oberfläche. Liest die Einrichtung eines Ziels aus scripts/data.gd
## (Dekoliste, Möbel im Grundrisscode, Beute) und schreibt Änderungen zurück. Kommentare bleiben erhalten.
##
## Ein Objekt hat: art ("deko", "moebel" oder "beute"), rect (Unterfelder, Ende exklusiv), orig (Lage beim Laden),
## zeile (Zeilennummer in data.gd). Möbel tragen zusätzlich code (Grundrisszeichen), Deko kind und optional blick.
## Beute hat id; ihre Position ist die Lage des Feldes, das sie trägt.

const BLICKE := ["sued", "west", "nord", "ost"]
const BLICK_STANDARD := "west"  # wie im Spiel, wenn ein Eintrag keinen Blick nennt
const KINDS_MIT_BLICK := ["stuhl", "sessel"]
const KIND_BILD := "bild"  # Wandbild: hängt an der Mauer, rastet fein ein, darf auf Mauerfeldern liegen
const SCHRITT_WAND := 4  # Viertelfelder für Wandbilder
const BLOCKIERT := ["W", "D", "F", "o", "T"]  # Mauer, Tür, Fenster, Außenbereich und Treppe: dort steht kein Möbel
const MOEBEL_ARTEN := {
	"R": "regal", "G": "kommode", "H": "theke", "N": "pflanze", "P": "schreibtisch",
	"Z": "zeitung", "C": "vitrine", "S": "safe", "K": "kasse",
}
const BODEN := "."

## Schrittweite beim Verschieben: ganze Felder, Wandbilder fein.
static func schritt_fuer(kind: String) -> int:
	return SCHRITT_WAND if kind == KIND_BILD else Sim.SUB

## Wert auf das Raster ziehen.
static func einrasten(wert: float, schritt: int) -> int:
	return roundi(wert / schritt) * schritt

## Nächster Blick im Kreis (Sitz und Vorderseite zeigen gemeinsam dorthin).
static func blick_weiter(blick: String) -> String:
	var k := BLICKE.find(blick)
	return BLICKE[(k + 1) % BLICKE.size()]

static func ueberlappt(a: Array, b: Array) -> bool:
	return int(a[0]) < int(b[2]) and int(b[0]) < int(a[2]) and int(a[1]) < int(b[3]) and int(b[1]) < int(a[3])

## Liegt Rechteck a vollständig in Rechteck b?
static func innen(a: Array, b: Array) -> bool:
	return int(a[0]) >= int(b[0]) and int(a[1]) >= int(b[1]) and int(a[2]) <= int(b[2]) and int(a[3]) <= int(b[3])

static func _zeile_mit(zeilen: PackedStringArray, von: int, bis: int, text: String) -> int:
	for i in range(von, bis):
		if zeilen[i].strip_edges().begins_with(text):
			return i
	return -1

## Anfang (Öffnungszeile) und Ende (Schlusszeile) eines Blocks mit der Schlusszeile schluss, ab der Zeile von.
static func _block(zeilen: PackedStringArray, von: int, bis: int, oeffnung: String, schluss: String) -> Vector2i:
	var a := _zeile_mit(zeilen, von, bis, oeffnung)
	if a < 0:
		return Vector2i(-1, -1)
	for j in range(a + 1, bis):
		if zeilen[j].strip_edges() == schluss:
			return Vector2i(a, j)
	return Vector2i(-1, -1)

## Zeilenbereich des Ziels im Block ZIELE_ROH (Öffnung und Schluss).
static func _zielblock(zeilen: PackedStringArray, ziel: String) -> Vector2i:
	var start := _zeile_mit(zeilen, 0, zeilen.size(), "const ZIELE_ROH")
	if start < 0:
		return Vector2i(-1, -1)
	var oeffnung := _zeile_mit(zeilen, start, zeilen.size(), "\"%s\": {" % ziel)
	if oeffnung < 0:
		return Vector2i(-1, -1)
	for j in range(oeffnung + 1, zeilen.size()):
		if zeilen[j] == "\t},":
			return Vector2i(oeffnung, j)
	return Vector2i(-1, -1)

static func _deko_block(zeilen: PackedStringArray, ziel: String) -> Vector2i:
	var start := _zeile_mit(zeilen, 0, zeilen.size(), "const DEKO")
	if start < 0:
		return Vector2i(-1, -1)
	return _block(zeilen, start, zeilen.size(), "\"%s\": [" % ziel, "],")

static func _rect_aus(text: String) -> Array:
	var m := RegEx.create_from_string("\"rect\": \\[(\\d+), (\\d+), (\\d+), (\\d+)\\]").search(text)
	return [int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)), int(m.get_string(4))]

## Alle Objekte eines Ziels aus dem Text der Datei.
static func lies(text: String, ziel: String) -> Array:
	var zeilen := text.split("\n")
	var out: Array = []
	var deko := _deko_block(zeilen, ziel)
	if deko.x >= 0:
		for j in range(deko.x + 1, deko.y):
			var zeile := zeilen[j]
			if not zeile.contains("{\"kind\""):
				continue
			var kind := RegEx.create_from_string("\"kind\": \"(\\w+)\"").search(zeile).get_string(1)
			var e := {"art": "deko", "kind": kind, "rect": _rect_aus(zeile), "zeile": j}
			e["orig"] = (e.rect as Array).duplicate()
			var blick := RegEx.create_from_string("\"blick\": \"(\\w+)\"").search(zeile)
			if blick:
				e["blick"] = blick.get_string(1)
			out.append(e)
	var ziel_bl := _zielblock(zeilen, ziel)
	if ziel_bl.x < 0:
		return out
	var paint := _block(zeilen, ziel_bl.x, ziel_bl.y, "\"paint\": [", "],")
	if paint.x >= 0:
		var re := RegEx.create_from_string("^\\s*\\[(\\d+), (\\d+), (\\d+), (\\d+), \"(.)\"")
		for j in range(paint.x + 1, paint.y):
			var m := re.search(zeilen[j])
			if m == null or not MOEBEL_ARTEN.has(m.get_string(5)):
				continue
			var e := {"art": "moebel", "kind": MOEBEL_ARTEN[m.get_string(5)], "code": m.get_string(5), "zeile": j,
				"rect": [int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)), int(m.get_string(4))]}
			e["orig"] = (e.rect as Array).duplicate()
			out.append(e)
	var loot := _block(zeilen, ziel_bl.x, ziel_bl.y, "\"loot\": [", "],")
	if loot.x >= 0:
		var re_pos := RegEx.create_from_string("\"pos\": \\[(\\d+), (\\d+)\\]")
		var re_id := RegEx.create_from_string("\"id\": \"(\\w+)\"")
		for j in range(loot.x + 1, loot.y):
			var zeile := zeilen[j]
			var m := re_pos.search(zeile)
			# Türen und Fenster sind in der Beuteliste mit "locked" geführt und gehören nicht zur Einrichtung
			if m == null or zeile.contains("\"locked\""):
				continue
			var x := int(m.get_string(1)) * Sim.SUB
			var y := int(m.get_string(2)) * Sim.SUB
			var e := {"art": "beute", "kind": "beute", "id": re_id.search(zeile).get_string(1), "zeile": j,
				"rect": [x, y, x + Sim.SUB, y + Sim.SUB]}
			e["orig"] = (e.rect as Array).duplicate()
			out.append(e)
	return out

static func _deko_zeile(zeile: String, e: Dictionary) -> String:
	var r: Array = e.rect
	var neu := RegEx.create_from_string("\"rect\": \\[[^\\]]*\\]").sub(zeile, "\"rect\": [%d, %d, %d, %d]" % [r[0], r[1], r[2], r[3]])
	if not e.has("blick"):
		return neu
	var blick_re := RegEx.create_from_string("\"blick\": \"[a-z]+\"")
	if blick_re.search(neu):
		return blick_re.sub(neu, "\"blick\": \"%s\"" % e.blick)
	# Eintrag ohne Blickfeld: vor der schließenden Klammer des Eintrags einfügen
	return neu.insert(neu.find("}"), ", \"blick\": \"%s\"" % e.blick)

## Schreibt die Objekte zurück in den Text. Verschobene Möbel werden an ihrer alten Stelle zu Boden
## und am Ende der Farbliste neu eingetragen, damit sie über allem Vorherigen liegen. Ohne Änderung
## bleibt der Text gleich.
static func schreibe(text: String, ziel: String, objekte: Array) -> String:
	var zeilen := text.split("\n")
	var paint_ende := -1
	var ziel_bl := _zielblock(zeilen, ziel)
	if ziel_bl.x >= 0:
		var paint := _block(zeilen, ziel_bl.x, ziel_bl.y, "\"paint\": [", "],")
		paint_ende = paint.y
	var anhang: Array = []
	var einzug_re := RegEx.create_from_string("^\\s*")
	for o in objekte:
		var j: int = o.zeile
		match o.art:
			"deko":
				zeilen[j] = _deko_zeile(zeilen[j], o)
			"beute":
				var p: Array = o.rect
				zeilen[j] = RegEx.create_from_string("\"pos\": \\[\\d+, \\d+\\]").sub(zeilen[j], "\"pos\": [%d, %d]" % [int(p[0]) / Sim.SUB, int(p[1]) / Sim.SUB])
			"moebel":
				if o.rect == o.orig:
					continue
				var einzug := einzug_re.search(zeilen[j]).get_string()
				var r: Array = o.orig
				zeilen[j] = "%s[%d, %d, %d, %d, \".\"]," % [einzug, r[0], r[1], r[2], r[3]]
				var n: Array = o.rect
				anhang.append("%s[%d, %d, %d, %d, \"%s\"]," % [einzug, n[0], n[1], n[2], n[3], o.code])
	if paint_ende < 0 or anhang.is_empty():
		return "\n".join(zeilen)
	var liste := Array(zeilen)
	for k in range(anhang.size()):
		liste.insert(paint_ende + k, anhang[k])
	return "\n".join(PackedStringArray(liste))

## Grundriss eines Ziels aus dem Text: Breite, Höhe und die Zeichen je Unterfeld (Zeile für Zeile), in der
## Reihenfolge der Farbliste gemalt wie im Spiel. Der Editor liest so immer den Stand der Datei.
## Voraussetzung: die Unterfelder des Grundrisses sind 16 je Feld (wie Sim.SUB).
static func grundriss(text: String, ziel: String) -> Dictionary:
	var zeilen := text.split("\n")
	var ziel_bl := _zielblock(zeilen, ziel)
	var fein := _block(zeilen, ziel_bl.x, ziel_bl.y, "\"fine\": {", "},")
	var breite := 0
	var hoehe := 0
	var hintergrund := "o"
	var kopf := RegEx.create_from_string("\"w\": (\\d+), \"h\": (\\d+), \"bg\": \"(.)\"")
	for j in range(fein.x, fein.y):
		var m := kopf.search(zeilen[j])
		if m:
			breite = int(m.get_string(1))
			hoehe = int(m.get_string(2))
			hintergrund = m.get_string(3)
	var zellen := PackedByteArray()
	zellen.resize(breite * hoehe)
	zellen.fill(hintergrund.unicode_at(0))
	var paint := _block(zeilen, ziel_bl.x, ziel_bl.y, "\"paint\": [", "],")
	var re := RegEx.create_from_string("^\\s*\\[(\\d+), (\\d+), (\\d+), (\\d+), \"(.)\"")
	for j in range(paint.x + 1, paint.y):
		var m := re.search(zeilen[j])
		if m == null:
			continue
		var code := m.get_string(5).unicode_at(0)
		for y in range(int(m.get_string(2)), mini(int(m.get_string(4)), hoehe)):
			for x in range(int(m.get_string(1)), mini(int(m.get_string(3)), breite)):
				zellen[y * breite + x] = code
	return {"w": breite, "h": hoehe, "zellen": zellen}

static func _zeichen(grid: Dictionary, f: Vector2i) -> String:
	if f.x < 0 or f.y < 0 or f.x >= int(grid.w) or f.y >= int(grid.h):
		return "W"
	return char((grid.zellen as PackedByteArray)[f.y * int(grid.w) + f.x])

## Grundrisszeichen an einer Stelle (Unterfeld). Verschobene Möbel hinterlassen Boden, die anderen Möbel
## zählen mit ihrem Zeichen. Das Stück `ausser` (der Index, der geprüft wird) zählt nicht, sonst würde es
## die Mauer unter sich verdecken.
static func kachel(grid: Dictionary, objekte: Array, f: Vector2i, ausser := -1) -> String:
	for k in range(objekte.size()):
		var o: Dictionary = objekte[k]
		if k != ausser and o.art == "moebel" and _enthaelt(o.rect, f):
			return o.code
	for k in range(objekte.size()):
		var o: Dictionary = objekte[k]
		if k != ausser and o.art == "moebel" and o.rect != o.orig and _enthaelt(o.orig, f):
			return BODEN
	return _zeichen(grid, f)

static func _enthaelt(r: Array, f: Vector2i) -> bool:
	return f.x >= int(r[0]) and f.x < int(r[2]) and f.y >= int(r[1]) and f.y < int(r[3])

## Gründe, warum ein Objekt an seiner Stelle nicht passt (leer, wenn es passt).
static func konflikte(grid: Dictionary, objekte: Array, i: int) -> Array:
	var o: Dictionary = objekte[i]
	var r: Array = o.rect
	var gruende := []
	if int(r[0]) < 0 or int(r[1]) < 0 or int(r[2]) > int(grid.w) or int(r[3]) > int(grid.h):
		gruende.append(Texte.t("editor.grund.ausserhalb"))
	if o.art == "beute":
		return gruende
	if o.kind != KIND_BILD:
		for y in range(int(r[1]), int(r[3])):
			for x in range(int(r[0]), int(r[2])):
				if BLOCKIERT.has(kachel(grid, objekte, Vector2i(x, y), i)):
					gruende.append("blockiert")
					break
			if gruende.has("blockiert"):
				break
	for k in range(objekte.size()):
		var andere: Dictionary = objekte[k]
		if k == i or andere.art == "beute" or not ueberlappt(r, andere.rect):
			continue
		# Eine Kasse auf dem Tisch und ein Bild an der Wand sind mit Absicht enthalten, alles andere überschneidet sich
		if o.art == "moebel" and andere.art == "deko" and innen(o.rect, andere.rect):
			continue
		if o.art == "deko" and andere.art == "moebel" and innen(andere.rect, r):
			continue
		gruende.append(Texte.t("editor.grund.ueberschneidet"))
		break
	if o.kind != KIND_BILD:
		for b in objekte:
			if b.art == "beute" and ueberlappt(r, b.rect) and not innen(b.orig, o.orig):
				gruende.append("Beute")
				break
	return gruende
