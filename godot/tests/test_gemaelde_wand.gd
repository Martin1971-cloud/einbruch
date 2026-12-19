extends SceneTree
## Gemälde hängen nur an einer Wand: auf einem Feld ohne Wand lässt sich keines setzen. Der Pfeil im Grundriss zeigt
## von der Wand in den Raum, bei Wänden links und rechts zur Raummitte. Geprüft wird an einer Kopie, nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_gemaelde_wand.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	var daten: Dictionary = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	daten.loot = []
	var links := _feld(daten, func(k: Array) -> bool: return k[0] == "W" and k[1] != "W" and k[2] != "W" and k[3] != "W")
	var mitten := _feld(daten, func(k: Array) -> bool: return k.count("W") == 0)
	_pruefe("Es gibt ein Feld mit Wand links", links.x >= 0)
	_pruefe("Es gibt ein Feld ohne Wand", mitten.x >= 0)

	_pruefe("Ohne Wand lässt sich kein Gemälde setzen", GebaeudeBeute.setze(daten, mitten, "N", "landschaft", 1000) == "editor.beute_nur_wand")
	_pruefe("An der Wand lässt sich ein Gemälde setzen", GebaeudeBeute.setze(daten, links, "N", "landschaft", 1000) == "")
	_pruefe("Das Gemälde wird als Wandobjekt gespeichert", daten.loot[-1].get("wall", false) == true)
	_pruefe("Die Wand links zeigt nach Osten, in den Raum", GebaeudeBeute.wand_blick(daten, links) == "ost")
	_pruefe("Ohne Wand gibt es keine Blickrichtung", GebaeudeBeute.wand_blick(daten, mitten) == "")

	editor._daten = daten
	editor._zeige_etage(editor._etage)
	var gefunden := false
	for o in editor._ansicht.blick_objekte:
		if Vector2i(int(o.pos[0]), int(o.pos[1])) == links and o.blick == "ost":
			gefunden = true
	_pruefe("Das Gemälde zeigt im Grundriss einen Pfeil nach Osten", gefunden)

	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Das erste begehbare Feld, dessen Nachbarn (links, rechts, oben, unten) der Prüfung entsprechen. Leer: (-1, -1).
func _feld(daten: Dictionary, passt: Callable) -> Vector2i:
	var karte: Array = daten.map
	for y in range(1, karte.size() - 1):
		var zeile := String(karte[y])
		for x in range(1, zeile.length() - 1):
			if zeile.substr(x, 1) != ".":
				continue
			var nachbarn := [String(karte[y]).substr(x - 1, 1), String(karte[y]).substr(x + 1, 1), String(karte[y - 1]).substr(x, 1), String(karte[y + 1]).substr(x, 1)]
			if passt.call(nachbarn):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
