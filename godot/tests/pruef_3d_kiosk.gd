extends SceneTree
const H := preload("res://tests/helfer_3d.gd")
## Visuelle Prüfung der 3D-Ausführung im Kiosk: speichert Bilder an den Schlüsselmomenten.
## Aufruf: godot --rendering-driver opengl3 --path . --script res://tests/pruef_3d_kiosk.gd -- <Ordner>
var _frames := 0
var _step := 0
var _main: Node
var _wait := 0
var _out := "/tmp"
var _shots := [[18.0, "01_tuer_offen"], [40.0, "02_kasse_nehmen"], [58.0, "03_wertschrank_auf"], [64.0, "04_beute_traegt"], [72.0, "05_flucht"]]
var _next := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]


func _process(_d: float) -> bool:
	_frames += 1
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
			_ausfuehrung_beobachten()
	return false


## Spielstand: Leihwagen und Geld für das Beispielteam, dann die Stadt.
func _starte() -> void:
	H.spiel_zuruecksetzen(root)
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


## Der Einbruchsplan für Teo: Tür, Kasse, Wertschrank, Wagen rufen und einsteigen.
func _planung() -> void:
	var pl = _main.current
	var plan := [
		{"t": "MOVE", "to": "aussen_eingang"},
		{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
		{"t": "OPEN", "on": "eingangstuer"},
		{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
		{"t": "TOOL", "tool": "lockpick", "on": "kasse"},
		{"t": "OPEN", "on": "kasse"},
		{"t": "TAKE", "loot": "kasse"},
		{"t": "MOVE", "cell": [8, 3]},
		{"t": "TOOL", "tool": "lockpick", "on": "safe"},
		{"t": "OPEN", "on": "safe"},
		{"t": "TAKE", "loot": "safe"},
		{"t": "CALL_CAR"},
		{"t": "MOVE", "to": "fluchtwagen", "board": true},
	]
	H.plan_setzen(pl, plan)
	_step = 3


func _ausfuehren() -> void:
	var cur = _main.current
	print("Vorschau: %s" % cur._res.get("status", "?"))
	# Ausführung läuft nur mit einer gespeicherten Planung (wie im Spiel über das Auswahlfenster)
	H.planung_speichern_und_starten(cur)
	_step = 4


## Bilder an den Schlüsselmomenten, bis die Ausführung endet.
func _ausfuehrung_beobachten() -> void:
	_wait += 1
	var cur = _main.current
	if cur.get("sim") != null:
		_bilder_zum_zeitpunkt(cur)
	if cur.finished or _wait > 4000:
		print("Ende: %s" % str(cur.sim.status))
		for l in cur.sim.log_lines:
			print("  ", l)
		quit(0)


## Speichert alle Bilder, deren Zeitpunkt erreicht ist, und meldet den Kassenbeutel.
func _bilder_zum_zeitpunkt(cur: Node) -> void:
	while _next < _shots.size() and cur.sim.time >= _shots[_next][0]:
		root.get_texture().get_image().save_png(_out.path_join(_shots[_next][1] + ".png"))
		print("Bild: %s bei %.1f s" % [_shots[_next][1], cur.sim.time])
		var n = cur._loot_nodes.get("kasse")
		if n != null:
			print("  Kassenbeutel sichtbar=%s pos=%s scale=%s" % [str(n.visible), str(n.position), str(n.scale)])
		_next += 1
