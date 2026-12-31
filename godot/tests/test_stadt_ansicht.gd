extends SceneTree
## Orte ohne Grundriss: in der Stadt anklickbar, mit Bild und Hinweis; das Ziel der Planung bleibt.
## Aufruf: godot --headless --path . --script res://tests/test_stadt_ansicht.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	await process_frame
	var spiel: Node = root.get_node("/root/Game")
	var daten: Script = load("res://scripts/data.gd")
	var texte: Script = load("res://scripts/texte.gd")
	spiel.reset()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.go("town")
	await process_frame
	var stadt: Node = main.current
	var ziel: String = spiel.target_id
	for o in daten.OTHER_PLACES.filter(func(p: Dictionary) -> bool: return p.get("ansicht", false)):
		stadt._map.picked.emit(o.id)
		await process_frame
		var zeilen: Array = stadt._loc_box.get_children().map(func(c: Node) -> String: return c.text if c is Label else "")
		_check(zeilen.has(texte.t("stadt.keine_planung")) and spiel.target_id == ziel, "%s: Hinweis, das Ziel bleibt" % o.id)
		_check(stadt._image_box.get_children().any(func(c: Node) -> bool: return c is TextureRect), "%s hat ein Bild" % o.id)
	stadt._map.picked.emit(ziel)
	await process_frame
	_check(stadt._ort == "" and stadt._gespraech.visible, "Zurück beim Ziel steht das Gespräch wieder da")
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
