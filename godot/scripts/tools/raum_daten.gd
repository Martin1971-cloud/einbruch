class_name RaumDaten
extends RefCounted
## Rechenlogik des Raumeditors ohne Oberfläche. Liest die Einrichtung eines Ziels aus gebaeude/<ziel>.json
## (Dekoliste, Möbel im Grundriss, Beute) und schreibt Änderungen zurück.
##
## Ein Objekt hat: art ("deko", "moebel" oder "beute"), rect (Unterfelder, Ende exklusiv), orig (Lage beim Laden),
## index (Platz in der Liste des Layouts: deko, fine.paint oder loot).
## Möbel tragen zusätzlich code (Grundrisszeichen), Deko kind und optional blick.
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

static func pfad(ziel: String) -> String:
	return GameData.layout_pfad(ziel)


## Wohin gespeichert wird. Im Editor (Projektordner) direkt in die Layout-Datei. In einer exportierten Version ist
## res:// nur lesbar, dort landet die Datei im Benutzerordner und muss von Hand nach gebaeude/ kopiert werden.
static func speicher_pfad(ziel: String, im_editor: bool) -> String:
	return pfad(ziel) if im_editor else "user://gebaeude_%s.json" % ziel


static func _rect(a: Array) -> Array:
	return [int(a[0]), int(a[1]), int(a[2]), int(a[3])]


## Alle Objekte eines Ziels aus dem Layout (siehe JsonLesen für die Zahlen).
static func lies(layout: Dictionary) -> Array:
	var out: Array = []
	var deko: Array = layout.get("deko", [])
	for i in range(deko.size()):
		var d: Dictionary = deko[i]
		var e := {"art": "deko", "kind": d.kind, "rect": _rect(d.rect), "index": i}
		e["orig"] = (e.rect as Array).duplicate()
		if d.has("blick"):
			e["blick"] = d.blick
		out.append(e)
	var paint: Array = layout.get("fine", {}).get("paint", [])
	for i in range(paint.size()):
		var p: Array = paint[i]
		var code := str(p[4])
		if not MOEBEL_ARTEN.has(code):
			continue
		var e := {"art": "moebel", "kind": MOEBEL_ARTEN[code], "code": code, "index": i, "rect": _rect(p)}
		e["orig"] = (e.rect as Array).duplicate()
		out.append(e)
	var loot: Array = layout.get("loot", [])
	for i in range(loot.size()):
		var l: Dictionary = loot[i]
		# Türen und Fenster sind in der Beuteliste mit "locked" geführt und gehören nicht zur Einrichtung
		if not l.has("pos") or l.has("locked"):
			continue
		var x := int(l.pos[0]) * Sim.SUB
		var y := int(l.pos[1]) * Sim.SUB
		var e := {"art": "beute", "kind": "beute", "id": l.id, "index": i, "rect": [x, y, x + Sim.SUB, y + Sim.SUB]}
		e["orig"] = (e.rect as Array).duplicate()
		out.append(e)
	return out


## Schreibt die Objekte zurück in eine Kopie des Layouts. Verschobene Möbel werden an ihrer alten Stelle zu Boden
## und am Ende der Farbliste neu eingetragen, damit sie über allem Vorherigen liegen. Ohne Änderung
## bleibt das Layout gleich.
static func schreibe(layout: Dictionary, objekte: Array) -> Dictionary:
	var out := layout.duplicate(true)
	var paint: Array = out.fine.paint
	var anhang: Array = []
	var behalten_deko := {}
	var behalten_moebel := {}
	for o in objekte:
		match o.art:
			"deko":
				behalten_deko[o.index] = true
				var d: Dictionary = out.deko[o.index]
				d.rect = _rect(o.rect)
				if o.has("blick"):
					d.blick = o.blick
			"beute":
				var p: Array = o.rect
				out.loot[o.index].pos = [floori(p[0] / float(Sim.SUB)), floori(p[1] / float(Sim.SUB))]
			"moebel":
				if o.index < 0:
					anhang.append([o.rect[0], o.rect[1], o.rect[2], o.rect[3], o.code])
					continue
				behalten_moebel[o.index] = true
				if o.rect != o.orig:
					paint[o.index] = [o.orig[0], o.orig[1], o.orig[2], o.orig[3], BODEN]
					anhang.append([o.rect[0], o.rect[1], o.rect[2], o.rect[3], o.code])
	# Entfernte Stücke: Möbel werden zu Boden, Deko fällt aus der Liste
	for i in range(paint.size()):
		if MOEBEL_ARTEN.has(str(paint[i][4])) and not behalten_moebel.has(i):
			paint[i] = [paint[i][0], paint[i][1], paint[i][2], paint[i][3], BODEN]
	if out.has("deko"):
		var deko_neu: Array = []
		for i in range(out.deko.size()):
			if behalten_deko.has(i):
				deko_neu.append(out.deko[i])
		out.deko = deko_neu
	paint.append_array(anhang)
	return out


## Grundriss eines Ziels: Breite, Höhe und die Zeichen je Unterfeld, in der Reihenfolge der Farbliste gemalt
## wie im Spiel. Voraussetzung: die Unterfelder des Grundrisses sind 16 je Feld (wie Sim.SUB).
static func grundriss(layout: Dictionary) -> Dictionary:
	var fein: Dictionary = layout.get("fine", {})
	var breite := int(fein.get("w", 0))
	var hoehe := int(fein.get("h", 0))
	var zellen := PackedByteArray()
	zellen.resize(breite * hoehe)
	zellen.fill(str(fein.get("bg", "o")).unicode_at(0))
	for p in fein.get("paint", []):
		var code := str(p[4]).unicode_at(0)
		for y in range(int(p[1]), mini(int(p[3]), hoehe)):
			for x in range(int(p[0]), mini(int(p[2]), breite)):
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
				gruende.append(Texte.t("editor.grund.beute"))
				break
	return gruende
