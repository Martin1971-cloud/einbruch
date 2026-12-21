extends SceneTree
## Prüft die Warnung im Planer, wenn die Beute nicht in den gewählten Fluchtwagen passt (Kiosk: Kasse und Wertschrank sind „mittel“).
## Aufruf: godot --headless --path . --script res://tests/test_fahrzeug_warnung.gd
var _fails := 0
var _frames := 0
var _main: Node
var _G: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_G = root.get_node("/root/Game")
		_G.reset()
		_G.target_id = "kiosk"
		for tid in GameData.TOOLS:
			_G.tools_owned[tid] = true
		_G.team = []
		for c in GameData.CREW:
			if c.id == "teo":
				var d: Dictionary = c.duplicate(true)
				d["gear"] = []
				_G.team.append(d)
		_G.car_id = "kleinwagen"
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		var p = _main.current
		print("Ohne Informationen")
		_G.intel["kiosk"] = 0
		_check(p._koennte_zu_gross(), "Kleinwagen: allgemeiner Hinweis, dass Beute zu groß sein könnte")
		_check(p._zu_grosse_beute().is_empty(), "Kleinwagen ohne Informationen: keine Namen")
		print("Mit Informationen")
		_G.intel["kiosk"] = 1
		var namen: Array = p._zu_grosse_beute()
		_check(not p._koennte_zu_gross(), "Mit Informationen: kein allgemeiner Hinweis mehr")
		_check(namen.size() == 2, "Kleinwagen: genau zwei Beutestücke zu groß (%d)" % namen.size())
		var erwartet: Array = []
		for l in p.target.loot:
			if not l.get("leer", false) and str(l.size) == "mittel" and float(l.get("value", 0)) > 0.0:
				erwartet.append(Texte.t(str(l.name)))
		_check(namen == erwartet, "Die genannten Namen sind genau die zu großen Beutestücke (%s)" % str(namen))
		print("Wagen mit passendem Laderaum")
		_G.car_id = "limo"
		_check(p._zu_grosse_beute().is_empty(), "Limousine (mittel): keine Warnung für den Kiosk")
		_G.car_id = "kombi"
		_check(p._zu_grosse_beute().is_empty(), "Kombi (groß): keine Warnung für den Kiosk")
		print("Ergebnis: %s" % ("ok" if _fails == 0 else "%d Fehler" % _fails))
		quit(1 if _fails > 0 else 0)
	return false
