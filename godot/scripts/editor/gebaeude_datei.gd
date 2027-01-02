class_name GebaeudeDatei
extends RefCounted
## Lesen und Schreiben einer Gebäudedatei (gebaeude/<id>.json). Der Editor und das Spiel nutzen dasselbe Format.
## Die Reihenfolge der Schlüssel bleibt erhalten, damit Änderungen in der Datei sichtbar und klein bleiben.

## Version des Gebäudeformats. 2 = Möbel mit Grundfläche (Liste "moebel"). Dateien ohne "version" gelten als 1.
const FORMAT_VERSION := 2


## Ordner der Gebäudedateien. Als EXE liegt er neben der Datei (beschreibbar), im Projekt in res://gebaeude.
static func ordner() -> String:
	if OS.has_feature("gebaeude_editor"):
		return OS.get_executable_path().get_base_dir().path_join("gebaeude")
	return ProjectSettings.globalize_path("res://gebaeude")


static func lade(pfad: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(pfad)
	var daten = JSON.parse_string(text)
	if typeof(daten) != TYPE_DICTIONARY:
		return {}
	return daten


static func speichere(pfad: String, daten: Dictionary) -> bool:
	var datei := FileAccess.open(pfad, FileAccess.WRITE)
	if datei == null:
		return false
	var ausgabe := daten.duplicate(true)
	ausgabe["version"] = FORMAT_VERSION
	datei.store_string(JSON.stringify(ausgabe, "  ") + "\n")
	return true


## Zeichnung aus der Karte neu bauen, bevor gespeichert wird. Sonst zeigt das Spiel die alten Felder.
static func aktualisiere_zeichnung(daten: Dictionary) -> void:
	var paint := paint_aus_karte(daten.map, daten.get("deko", []))
	_zusaetze_uebernehmen(daten["fine"].get("paint", []), paint)
	daten["fine"]["paint"] = paint


## Angaben, die nicht aus der Karte folgen (die Stufenzahl einer Treppe), bleiben am unveränderten Feld erhalten.
static func _zusaetze_uebernehmen(alt: Array, neu: Array) -> void:
	for eintrag: Array in alt:
		if eintrag.size() <= 5:
			continue
		for ziel: Array in neu:
			if range(4).all(func(i): return float(ziel[i]) == float(eintrag[i])) and ziel[4] == eintrag[4]:
				ziel.append_array(eintrag.slice(5))


## Zeichnung aus der Karte: zuerst die Theken als durchgehende Stücke, dann je Zeile zusammenhängende Felder
## gleicher Art, Tür und Fenster je Feld. Die Kasse kommt so über die Theke: ohne Theke darunter hinge sie in
## der Luft. Ausgenommen ist eine Kasse auf einem Tisch (deko).
static func paint_aus_karte(karte: Array, deko := []) -> Array:
	var paint := []
	for reihe in reihen(_ohne_tischkassen(karte, deko), "HK"):
		paint.append([reihe.position.x * 16, reihe.position.y * 16, reihe.end.x * 16, reihe.end.y * 16, "H"])
	for y in range(karte.size()):
		var zeile: String = karte[y]
		var x := 0
		while x < zeile.length():
			var c := zeile[x]
			if c == "o" or c == "H":
				x += 1
				continue
			var x1 := x
			while x1 + 1 < zeile.length() and zeile[x1 + 1] == c and c != "D" and c != "F":
				x1 += 1
			paint.append([x * 16, y * 16, (x1 + 1) * 16, (y + 1) * 16, c])
			x = x1 + 1
	return paint


static func _ohne_tischkassen(karte: Array, deko: Array) -> Array:
	var out := karte.duplicate()
	for e in deko:
		if e.kind != "tisch":
			continue
		for y in range(int(e.rect[1]) / 16, ceili(float(e.rect[3]) / 16.0)):
			for x in range(int(e.rect[0]) / 16, ceili(float(e.rect[2]) / 16.0)):
				if y < out.size() and x < String(out[y]).length() and String(out[y])[x] == "K":
					out[y] = String(out[y]).substr(0, x) + "." + String(out[y]).substr(x + 1)
	return out


## Zusammenhängende gerade Reihen der Zeichen: erst nach rechts, ein einzelnes Feld auch nach unten.
static func reihen(karte: Array, zeichen: String) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var belegt := {}
	var ist := func(f: Vector2i) -> bool:
		return f.y < karte.size() and f.x < String(karte[f.y]).length() and String(karte[f.y])[f.x] in zeichen and not belegt.has(f)
	for y in karte.size():
		for x in String(karte[y]).length():
			var feld := Vector2i(x, y)
			if not ist.call(feld):
				continue
			var richtung := Vector2i.RIGHT if ist.call(feld + Vector2i.RIGHT) else Vector2i.DOWN
			var ende := feld
			while ist.call(ende):
				belegt[ende] = true
				ende += richtung
			out.append(Rect2i(feld, ende - richtung - feld + Vector2i.ONE))
	return out


## Name eines Gebäudes: klein, ohne Umlaute und Leerzeichen, Anfang mit einem Buchstaben (CLAUDE.md, IDs).
static func id_gueltig(id: String) -> bool:
	return RegEx.create_from_string("^[a-z][a-z0-9_]*$").search(id) != null


## Etagen eines neuen Gebäudes: Kennung und Anzeigename, von unten nach oben.
const ETAGEN_NAMEN := [["eg", "EG"], ["og", "OG"], ["og2", "2. OG"], ["og3", "3. OG"]]


## Leeres Gebäude mit Innenmaß breite x hoehe und so vielen Etagen. Jede Etage ist ein eigener Block
## aus außen einem Ring aus o, dann Wand, innen Boden; die Blöcke liegen untereinander in der Karte.
## Ohne Eingang, Türen und Beute, damit der Editor von Null an bearbeitet werden kann.
static func leer(breite: int, hoehe: int, etagen: int) -> Dictionary:
	var karte := []
	var floors := []
	for nr in clampi(etagen, 1, ETAGEN_NAMEN.size()):
		var von := karte.size()
		floors.append({"id": ETAGEN_NAMEN[nr][0], "name": ETAGEN_NAMEN[nr][1], "rows": [von, von + hoehe + 4]})
		for y in range(hoehe + 4):
			var zeile := ""
			for x in range(breite + 4):
				var rand := x == 0 or y == 0 or x == breite + 3 or y == hoehe + 3
				var wand := x == 1 or y == 1 or x == breite + 2 or y == hoehe + 2
				zeile += "o" if rand else ("W" if wand else ".")
			karte.append(zeile)
	return {
		"deko": [],
		"doors": [],
		"fine": {"bg": "o", "h": karte.size() * 16, "paint": paint_aus_karte(karte), "sub": 16, "w": (breite + 4) * 16},
		"floors": floors,
		"loot": [],
		"map": karte,
		"points": {},
		"rooms": [],
		"sensors": [],
		"treppen": [],
		"version": FORMAT_VERSION,
	}
