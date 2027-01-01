extends SceneTree
## Beute-Marker im Grundriss: jedes Beute-Feld bekommt einen Marker, auch wenn ein Möbel darunter steht.
## Geprüft wird im Editor an einer Kopie von kuriositaet, nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_beute_marker.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	var daten: Dictionary = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	daten.erase("moebel")
	var feld := _freies_feld(daten)
	_pruefe("Es gibt ein freies Feld", feld.x >= 0)
	_pruefe("Eine Pflanze steht auf dem Feld", GebaeudeMoebel.setze(daten, feld, "N") == "")
	_pruefe("Beute auf der Pflanze setzen", GebaeudeBeute.setze(daten, feld, "N", "diamant", 1000) == "")

	editor._daten = daten
	editor._zeige_etage(editor._etage)
	_pruefe("Der Grundriss kennt alle Beute-Felder", editor._ansicht.beute_felder.size() == daten.loot.size())
	_pruefe("Das Feld mit Beute auf dem Möbel ist markiert", feld in editor._ansicht.beute_felder)
	_pruefe("Der Marker ändert das Zeichen nicht", daten.map[feld.y][feld.x] == "N")

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _freies_feld(daten: Dictionary) -> Vector2i:
	for y in range(daten.map.size()):
		for x in range(daten.map[y].length()):
			if daten.map[y][x] == "." and not _beute_dort(daten, Vector2i(x, y)) and not GebaeudeDeko.steht_dort(daten, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _beute_dort(daten: Dictionary, feld: Vector2i) -> bool:
	for l in daten.loot:
		if Vector2i(int(l.pos[0]), int(l.pos[1])) == feld:
			return true
	return false


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
