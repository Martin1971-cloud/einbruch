extends SceneTree
## Der Zeitplan ist so hoch, wie das Team ihn braucht: mit einer Person niedriger als mit vier, der Grundriss bekommt
## den Platz. Die Phasenansicht bekommt wieder mehr Höhe.
## Aufruf: godot --headless --path . --script res://tests/test_zeitplan_hoehe.gd
var _fails := 0
var _frames := 0
var _main: Node
var _G: Node
var _eine := Vector2.ZERO  # Höhen mit einer Person: Zeitplan, Grundriss


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		root.size = Vector2i(1920, 1080)
		_G = root.get_node("/root/Game")
		_G.reset()
		_G.target_id = "kiosk"
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_plane_mit(1)
	elif _frames == 5:
		_check(not _main.current._gantt.is_visible_in_tree(), "Ohne Schritt ist der Zeitplan zu")
		_main.current._zeit_kopf.button_pressed = true
	elif _frames == 8:
		_eine = Vector2(_main.current._gantt.size.y, _main.current._grid.size.y)
		_plane_mit(4)
	elif _frames == 11:
		_main.current._zeit_kopf.button_pressed = true
	elif _frames == 14:
		var p = _main.current
		_check(p._gantt.size.y > _eine.x + 60.0, "Mit vier Personen ist der Zeitplan höher (%d statt %d)" % [p._gantt.size.y, _eine.x])
		_check(p._grid.size.y < _eine.y - 60.0, "Mit einer Person bekommt der Grundriss den Platz (%d statt %d)" % [_eine.y, p._grid.size.y])
		p._zeige_phasen(true)
	elif _frames == 20:
		var p = _main.current
		_check(p._zeit_reihe.size.y > 250.0, "Die Phasenansicht hat genug Höhe (%d)" % p._zeit_reihe.size.y)
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false


func _plane_mit(anzahl: int) -> void:
	_G.team = []
	for c in GameData.CREW:
		if _G.team.size() < anzahl:
			var d: Dictionary = c.duplicate(true)
			d["gear"] = []
			_G.team.append(d)
	_main.go("planner")
