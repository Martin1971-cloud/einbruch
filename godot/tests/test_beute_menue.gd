extends SceneTree
## Beute aus Kasse und Wertschrank ist im Planer-Menü entnehmbar, sobald das Objekt offen ist.
## Prüft das Menü auf dem Feld des Objekts, nicht nur die Simulation.
## Aufruf: godot --headless --path godot --script res://tests/test_beute_menue.gd
var _fails := 0
var _frames := 0
var _main: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _entnehmbar(p, feld: Vector2i, lid: String) -> bool:
	for x in p._object_entries(feld):
		if x[2] and str(x[1].get("t", "")) == "TAKE" and str(x[1].get("loot", "")) == lid:
			return true
	return false


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var G = root.get_node("/root/Game")
		G.reset()
		G.target_id = "kiosk"
		G.tools_owned["lockpick"] = true
		G.team = []
		for c in GameData.CREW:
			if c.id == "otto":
				var d: Dictionary = c.duplicate(true)
				d["gear"] = ["gloves"]
				G.team.append(d)
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		var p = _main.current
		p._active = "otto"
		var schritte := [
			{"t": "MOVE", "to": "aussen_eingang"},
			{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
			{"t": "OPEN", "on": "eingangstuer"},
			{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
			{"t": "TOOL", "tool": "lockpick", "on": "kasse"},
			{"t": "OPEN", "on": "kasse"},
			{"t": "MOVE", "cell": [8, 2]},
			{"t": "TOOL", "tool": "lockpick", "on": "safe"},
			{"t": "OPEN", "on": "safe"},
		]
		for s in schritte:
			p._add("otto", s)
		p._on_changed()
		var kasse := Vector2i(-1, -1)
		var safe := Vector2i(-1, -1)
		for l in GameData.TARGETS["kiosk"].loot:
			if l.id == "safe":
				safe = Sim._v2i(l.pos)
			if l.id == "kasse":
				kasse = Sim._v2i(l.pos)
		_check(_entnehmbar(p, kasse, "kasse"), "Kasse: Beute nehmen wird angeboten, wenn sie offen ist")
		_check(_entnehmbar(p, safe, "safe"), "Wertschrank: Beute nehmen wird angeboten, wenn er offen ist")
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
