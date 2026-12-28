extends SceneTree
const H := preload("res://tests/helfer_3d.gd")
## Profiling der 3D-Ansicht: Zeit je Bildteil (Software-Rendering, Testumgebung).
## Aufruf: xvfb-run godot --rendering-driver opengl3 --path . --script res://tests/profil_3d.gd -- <Ordner>
var _frames := 0
var _step := 0
var _main: Node
var _wait := 0
var _done := false
var _out := "/tmp"
var _shots := [[6.0, "10_alle"], [14.0, "11_og"], [22.0, "12_eg"]]
var _picked := 0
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
		_starte()
		return false
	if _frames < 6:
		return false
	match _step:
		0:
			_stadt()
		1:
			_organisation()
		2:
			_planung()
		3:
			_ausfuehren()
		4:
			_beobachten()
	return false


## Testhaus mit viel Geld und voller Ermittlung, dann die Stadt.
func _starte() -> void:
	var G = H.spiel_zuruecksetzen(root)
	G.target_id = "testhaus"
	G.unlocked["testhaus"] = true
	G.setze_ermittlung("testhaus", 2)
	G.money = 1000000
	_main = H.szene_starten(root, "town")


func _stadt() -> void:
	root.get_node("/root/Game").setze_ermittlung(root.get_node("/root/Game").target_id, 1)
	_main.go("organisation")
	_step = 1


## Teo und Otto mit Ausrüstung, Otto nur als Fahrer.
func _organisation() -> void:
	var org = _main.current
	H.team_einstellen(org, root.get_node("/root/Game"))
	org._on_confirm()
	_step = 2


## Der Einbruchsplan für Teo: Tür, Stahltür mit Schneidbrenner, Goldbarren, Wagen.
func _planung() -> void:
	var pl = _main.current
	var plan := [
		{"t": "MOVE", "to": "aussen_eingang"},
		{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
		{"t": "OPEN", "on": "eingangstuer"},
		{"t": "MOVE", "cell": [8, 6]},
		{"t": "TOOL", "tool": "schneidbrenner", "on": "stahltuer"},
		{"t": "MOVE", "cell": [11, 6]},
		{"t": "MOVE", "cell": [12, 6]},
		{"t": "TOOL", "tool": "lockpick", "on": "goldbarren"},
		{"t": "OPEN", "on": "goldbarren"},
		{"t": "TAKE", "loot": "goldbarren"},
		{"t": "CALL_CAR"},
		{"t": "MOVE", "to": "fluchtwagen", "board": true},
	]
	H.plan_setzen(pl, plan)
	_step = 3


func _ausfuehren() -> void:
	var cur = _main.current
	print("Vorschau: %s" % cur._res.get("status", "?"))
	print("Problems vor Ausführung: %s" % str(cur._problems))
	# Ausführung läuft nur mit einer gespeicherten Planung (wie im Spiel über das Auswahlfenster)
	H.planung_speichern_und_starten(cur)
	print("Problems danach: %s" % str(cur._problems))
	_step = 4


## Nach 80 Schritten wird einmal gemessen. Sonst die Etagen und Bilder wie in der Prüfung.
func _beobachten() -> void:
	_wait += 1
	var cur = _main.current
	if _wait % 300 == 0:
		print("wait %d sim=%s" % [_wait, str(cur.get("sim") != null)])
	if cur.get("sim") != null and _wait >= 80 and not _done:
		_done = true
		_profiliere(cur)
		quit(0)
	if cur.get("sim") != null:
		_etagen_und_bilder(cur)
	if cur.get("finished") == null:
		if _wait > 600:
			print("Abbruch: Planung blieb stehen")
			quit(1)
		return
	if _next >= _shots.size() or cur.finished or _wait > 4000:
		print("Ende: %s" % str(cur.sim.status))
		for l in cur.sim.log_lines:
			print("  ", l)
		quit(0)


## Mittlere Zeit je Aufruf in Millisekunden, über n Wiederholungen.
func _mittel_ms(n: int, aufruf: Callable) -> float:
	var t0 := Time.get_ticks_usec()
	for _k in range(n):
		aufruf.call()
	return (Time.get_ticks_usec() - t0) / 1000.0 / n


func _sichtkegel_neu(cur: Node) -> void:
	cur._cone_key.clear()
	cur._update_cones()


## Misst Bildteile: Gesamtbild, Zustand, Etagen und Sichtkegel, zusätzlich mit einfacher Darstellung.
func _profiliere(cur: Node) -> void:
	var n := 60
	var Game = root.get_node("/root/Game")
	var full := _mittel_ms(n, func(): cur._process(0.016))
	var sync := _mittel_ms(n, func(): cur._sync_body())
	var floors := _mittel_ms(n, func(): cur._apply_floor_view())
	var cones := _mittel_ms(n, _sichtkegel_neu.bind(cur))
	Game.settings.einfach = true
	var cones_einfach := _mittel_ms(n, _sichtkegel_neu.bind(cur))
	Game.settings.einfach = false
	print("PROFIL einfache Darstellung Sichtkegel %.2f ms" % cones_einfach)
	print("PROFIL testhaus: Bild gesamt %.2f ms · Zustand %.2f ms · Etagen %.2f ms · Sichtkegel %.2f ms · Szenenknoten %d" % [full, sync, floors, cones, cur.get_child_count()])


## Zu den vorgesehenen Zeitpunkten die Etage wechseln und das Bild speichern.
func _etagen_und_bilder(cur: Node) -> void:
	if _picked < 2 and cur.sim.time >= [6.0, 14.0][_picked]:
		cur._on_floor_pick(["og", "eg"][_picked])
		_picked += 1
	while _next < _shots.size() and cur.sim.time >= _shots[_next][0]:
		root.get_texture().get_image().save_png(_out.path_join(_shots[_next][1] + ".png"))
		print("Bild: %s bei %.1f s" % [_shots[_next][1], cur.sim.time])
		_next += 1
