extends SceneTree
## Kopfzeile „Vorhaben“: Status ohne Wagen, mit Team und Wagen, und ausführbar nach einer gespeicherten Planung.
## Aufruf: godot --headless --path . --script res://tests/test_vorhaben.gd
var _fails := 0
var _frames := 0
var _main: Node
var _G: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


## Die Navigation wird erst im Lauf geladen: beim Übersetzen des Tests sind die Autoloads noch nicht bereit.
func _nav() -> Object:
	return load("res://scripts/ui/navigation.gd")


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_G = root.get_node("/root/Game")
		_G.reset()
		_G.setze_ermittlung("kiosk", 1)
		for tid in GameData.TOOLS:
			_G.tools_owned[tid] = true
		_G.target_id = "kiosk"
		_G.team = []
		for c in GameData.CREW:
			if c.id in ["teo", "ilja", "rosa"]:
				var d: Dictionary = c.duplicate(true)
				d["gear"] = []
				_G.team.append(d)
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		print("Status:")
		_G.car_id = ""
		_check(_nav().vorhaben_status().text == "vorhaben.offen", "ohne Wagen: Vorbereitung offen")
		_G.car_id = "limo"
		_check(_nav().vorhaben_status().text == "vorhaben.planbar", "mit Team und Wagen: planbar")
		var p = _main.current
		p._on_example()
		p._plan_name.text = "Test"
		p._save_plan()
		_check(_nav().vorhaben_status().text == "vorhaben.bereit", "gespeicherte Planung bringt alle ins Auto: ausführbar")
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
