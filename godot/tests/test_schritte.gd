extends SceneTree
## Prüft das Datenmodell des Ablaufplans: jeder Simulationsschritt erscheint genau einmal, zeitlich sortiert, mit Person.
## Aufruf: godot --headless --path . --script res://tests/test_schritte.gd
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
		_G.intel["kiosk"] = 1
		for tid in GameData.TOOLS:
			_G.tools_owned[tid] = true
		_G.target_id = "kiosk"
		_G.team = []
		for c in GameData.CREW:
			if c.id == "teo":
				var d: Dictionary = c.duplicate(true)
				d["gear"] = []
				_G.team.append(d)
		_G.car_id = "limo"
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		var p = _main.current
		p._on_example()
		var res: Dictionary = p._res
		var schritte: Array = p._schritte(res)
		var anzahl := 0
		for c in _G.team:
			anzahl += res.segments.get(c.id, []).size()
		print("Schritte")
		_check(schritte.size() == anzahl, "jeder Simulationsschritt ist genau einmal drin (%d von %d)" % [schritte.size(), anzahl])
		var sortiert := true
		for i in range(1, schritte.size()):
			if schritte[i].start < schritte[i - 1].start:
				sortiert = false
		_check(sortiert, "zeitlich sortiert")
		_check(schritte.size() > 0 and schritte[0].who == "Teodor", "Person steht im Schritt (%s)" % str(schritte[0].who) if schritte.size() > 0 else "keine Schritte")
		_check(schritte.size() > 0 and str(schritte[0].text) != "", "jeder Schritt hat einen Text")
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
