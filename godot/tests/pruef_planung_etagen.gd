extends SceneTree
## Visuelle Prüfung der Planung im Testgebäude (Etagen-Reiter, Etage je Person).
## Aufruf: godot --rendering-driver opengl3 --path . --script res://tests/pruef_planung_etagen.gd -- <Ordner>
var _frames := 0
var _step := 0
var _main: Node
var _wait := 0
var _out := "/tmp"
var _shots := [[20.0, "01_eingang"], [45.0, "02_stahltuer"], [70.0, "03_vitrine"], [95.0, "04_flucht"]]
var _next := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]


func _process(_d: float) -> bool:
	_frames += 1
	if _frames % 200 == 0:
		print("frame %d step %d" % [_frames, _step])
	if _frames == 2:
		var G = root.get_node("/root/Game")
		G.reset()
		G.car_id = "limo"  # Leihwagen im Autoverleih gemietet
		G.money = 30000  # Beispielteam kostet mehr als das Startkapital
		G.target_id = "testhaus"
		G.unlocked["testhaus"] = true
		G.setze_ermittlung("testhaus", 2)
		G.money = 1000000
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("town")
		return false
	if _frames < 6:
		return false
	var G = root.get_node("/root/Game")
	match _step:
		0:
			root.get_node("/root/Game").setze_ermittlung(root.get_node("/root/Game").target_id, 1)
			_main.go("organisation")
			_step = 1
		1:
			var org = _main.current
			for c in GameData.CREW:
				org._selected[c.id] = c.id in ["teo", "otto"]
				root.get_node("/root/Game").kleidung[c.id] = ["gloves", "sneakers"] if c.id == "teo" else []
			G.tools_owned["lockpick"] = true
			G.gear_owned["gloves"] = true
			G.gear_owned["sneakers"] = true
			org._burgle["otto"] = true
			org._build_people()
			org._refresh_summary()
			org._on_confirm()
			_step = 2
		2:
			var pl = _main.current
			var plan := [
				{"t": "MOVE", "to": "aussen_eingang"},
				{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
				{"t": "OPEN", "on": "eingangstuer"},
				{"t": "MOVE", "cell": [4, 8]},
				{"t": "TREPPE"},
				{"t": "MOVE", "cell": [4, 17]},
			]
			pl.plans["teo"] = plan.duplicate(true)
			pl._on_changed()
			_step = 3
		3:
			_wait += 1
			if _wait == 30:
				root.get_texture().get_image().save_png(_out.path_join("planung_etagen.png"))
				print("Bild gespeichert")
				quit(0)
	return false
