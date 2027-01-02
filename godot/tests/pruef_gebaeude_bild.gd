extends SceneTree
## Bildprüfung der 3D-Ausführung für ein beliebiges Gebäude (Wandfuß, Deko, Wände).
## Aufruf: godot --rendering-driver opengl3 --path . --script res://tests/pruef_gebaeude_bild.gd -- <Gebäude-ID> <Ordner> [alle]
var _frames := 0
var _step := 0
var _main: Node
var _wait := 0
var _ziel := "kiosk"
var _out := "/tmp"
var _alle_etagen := false
var _shots := [[3.0, "a_vor"], [12.0, "b_mitte"], [30.0, "c_spaet"]]
var _next := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_ziel = args[0]
	if args.size() > 1:
		_out = args[1]
	_alle_etagen = args.size() > 2 and args[2] == "alle" and GameData.TARGETS[_ziel].has("floors")


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var G = root.get_node("/root/Game")
		G.reset()
		G.car_id = "limo"  # Leihwagen im Autoverleih gemietet
		G.money = 30000  # Beispielteam kostet mehr als das Startkapital
		G.target_id = _ziel
		G.unlocked[_ziel] = true
		G.setze_ermittlung(_ziel, 2)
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
				org._selected[c.id] = c.id == "otto"
				root.get_node("/root/Game").kleidung[c.id] = []
			G.tools_owned["lockpick"] = true
			org._burgle["otto"] = true
			org._build_people()
			org._refresh_summary()
			org._on_confirm()
			_step = 2
		2:
			var pl = _main.current
			pl.plans["otto"] = [
				{"t": "MOVE", "to": "aussen_eingang"},
				{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
				{"t": "OPEN", "on": "eingangstuer"},
				{"t": "MOVE", "to": "fluchtwagen", "board": true},
			]
			pl._on_changed()
			_step = 3
		3:
			# Ausführung läuft nur mit einer gespeicherten Planung (wie im Spiel über das Auswahlfenster)
			_main.current._save_plan()
			_main.current._run_execution()
			_step = 4
		4:
			_wait += 1
			var cur = _main.current
			if _alle_etagen and _wait == 5:
				cur._on_floor_pick("alle")
			if cur.get("sim") != null:
				while _next < _shots.size() and cur.sim.time >= _shots[_next][0]:
					root.get_texture().get_image().save_png(_out.path_join(_shots[_next][1] + ".png"))
					print("Bild: %s bei %.1f s" % [_shots[_next][1], cur.sim.time])
					_next += 1
			if _next >= _shots.size() or _wait > 30000:
				quit(0)
	return false
