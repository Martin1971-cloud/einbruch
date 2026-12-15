extends SceneTree
## Visuelle Prüfung: Teodor und Greta vor dem Kuriositätenladen, danach Teodor im Gebäude.
## Greta ist im Spiel Fahrerin. Für diese Vorschau läuft sie als Einbrecherin: die Zeile „driver“ bei Greta in data.gd wird dafür kurz auf false gesetzt.
## Aufruf: xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tests/pruef_3d_kuro.gd -- <Ordner>
var _frames := 0
var _step := 0
var _main: Node
var _wait := 0
var _out := "/tmp"
var _shots := [[5.0, "01_vor_dem_gebaeude"], [22.0, "02_im_gebaeude"]]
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
		G.target_id = "kuriositaet"
		G.unlocked["kuriositaet"] = true
		G.intel["kuriositaet"] = 2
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
			_main.current._on_look()
			_main.current._on_look()
			_main.go("organisation")
			_step = 1
		1:
			var org = _main.current
			for c in GameData.CREW:
				org._selected[c.id] = c.id in ["teo", "greta", "otto"]
				org._gear_pick[c.id] = []
			G.tools_owned["lockpick"] = true
			org._build_people()
			org._build_shop()
			org._refresh_summary()
			org._on_confirm()
			_step = 2
		2:
			var pl = _main.current
			var teo := [
				{"t": "MOVE", "to": "aussen_eingang"},
				{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
				{"t": "OPEN", "on": "eingangstuer"},
				{"t": "MOVE", "cell": [7, 8]},
				{"t": "MOVE", "cell": [9, 8]},
				{"t": "CALL_CAR"},
				{"t": "MOVE", "to": "fluchtwagen", "board": true},
			]
			var greta := [{"t": "MOVE", "cell": [5, 11]}, {"t": "WARTE_AUF", "ms": "tuer_offen"}, {"t": "CALL_CAR"}, {"t": "MOVE", "to": "fluchtwagen", "board": true}]
			pl.plans["teo"] = teo
			pl.plans["greta"] = greta
			pl.plans["otto"] = [{"t": "MOVE", "to": "fluchtwagen", "board": true}]
			pl._on_changed()
			_step = 3
		3:
			var cur = _main.current
			print("Vorschau: %s" % cur._res.get("status", "?"))
			print("Problems vor Ausführung: %s" % str(cur._problems))
			cur._save_plan()
			cur._run_execution()
			print("Problems danach: %s" % str(cur._problems))
			_step = 4
		4:
			_wait += 1
			var cur = _main.current
			if _wait % 300 == 0: print("wait %d sim=%s" % [_wait, str(cur.get("sim") != null)])
			if cur.get("sim") != null:
				while _next < _shots.size() and cur.sim.time >= _shots[_next][0]:
					root.get_texture().get_image().save_png(_out.path_join(_shots[_next][1] + ".png"))
					print("Bild: %s bei %.1f s" % [_shots[_next][1], cur.sim.time])
					_next += 1
			if cur.get("finished") == null:
				if _wait > 600:
					print("Abbruch: Planung blieb stehen")
					quit(1)
				return false
			if cur.finished or _wait > 4000:
				print("Ende: %s" % str(cur.sim.status))
				for l in cur.sim.log_lines:
					print("  ", l)
				quit(0)
	return false
