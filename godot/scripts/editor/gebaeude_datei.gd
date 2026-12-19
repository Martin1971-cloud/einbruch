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
	daten["fine"]["paint"] = paint_aus_karte(daten.map)


## Zeichnung aus der Karte: je Zeile zusammenhängende Felder gleicher Art, Tür und Fenster je Feld.
## Dasselbe Verfahren wie der Gebäude-Generator, damit Karte und Zeichnung zusammenpassen.
static func paint_aus_karte(karte: Array) -> Array:
	var paint := []
	for y in range(karte.size()):
		var zeile: String = karte[y]
		var x := 0
		while x < zeile.length():
			var c := zeile[x]
			if c == "o":
				x += 1
				continue
			var x1 := x
			while x1 + 1 < zeile.length() and zeile[x1 + 1] == c and c != "D" and c != "F":
				x1 += 1
			paint.append([x * 16, y * 16, (x1 + 1) * 16, (y + 1) * 16, c])
			x = x1 + 1
	return paint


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
