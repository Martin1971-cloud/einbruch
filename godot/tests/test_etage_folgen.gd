extends SceneTree
## Prüft: Geht die gewählte Person über die Treppe in die andere Etage, zeigt der Grundriss diese Etage.
## Aufruf: godot --headless --path godot --script res://tests/test_etage_folgen.gd
var _fails := 0
var _frames := 0
var _main: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var G = root.get_node("/root/Game")
		G.reset()
		G.target_id = "testhaus"
		G.setze_ermittlung("testhaus", 1)
		G.team = []
		for c in GameData.CREW:
			if c.id == "teo":
				var d: Dictionary = c.duplicate(true)
				d["gear"] = []
				G.team.append(d)
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		var p = _main.current
		p._active = "teo"
		p._add("teo", {"t": "MOVE", "cell": [4, 8]})
		p._on_changed()
		_check(p._grid.view_floor == 0, "vor der Treppe zeigt der Grundriss das Erdgeschoss")
		p._add("teo", {"t": "TREPPE"})
		p._add("teo", {"t": "MOVE", "cell": [4, 17]})
		p._on_changed()
		_check(p._grid.view_floor == 1, "nach der Treppe zeigt der Grundriss das Obergeschoss")
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
