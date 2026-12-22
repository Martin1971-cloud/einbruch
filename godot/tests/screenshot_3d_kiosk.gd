extends SceneTree
## Screenshot der 3D-Ausführung (Kiosk, kleines Team): Teodor (Einbrecher) + Otto (Fahrer).
## Alle drei Beute-Stücke werden geplant. Prüft die Rechnung aus dem Durchlauf mit vollem Team.
## Aufruf: xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tests/screenshot_3d_kiosk.gd -- <Ordner für Bild>
var _frames := 0
var _step := 0
var _main: Node
var _wait := 0
var _out := "/tmp"
var _money_before := 0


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
			_beobachten()
		5:
			_auswertung()
	return false


## Spielstand: Leihwagen und Geld für das Beispielteam, dann die Stadt.
func _starte() -> void:
	var G = root.get_node("/root/Game")
	G.reset()
	G.car_id = "limo"  # Leihwagen im Autoverleih gemietet
	G.money = 30000  # Beispielteam kostet mehr als das Startkapital
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_main.go("town")


func _stadt() -> void:
	var G = root.get_node("/root/Game")
	_money_before = G.money
	print("Stadt: Geld %d €, Tag %d %s, Fahndung %d %%" % [G.money, G.day, G.clock_text(), int(G.heat)])
	_main.current._on_look()
	_main.current._on_look()
	print("Umsehen zweimal: Ermittlungsstufe %d" % G.intel["kiosk"])
	_main.go("organisation")
	_step = 1


## Nur Teodor (Einbrecher) und Otto (Fahrer) auswählen, Kleidung wie im Beispiel.
func _organisation() -> void:
	var G = root.get_node("/root/Game")
	var org = _main.current
	for c in GameData.CREW:
		org._selected[c.id] = c.id in ["teo", "otto"]
		org._gear_pick[c.id] = ["gloves", "sneakers"] if c.id == "teo" else []
	G.tools_owned["lockpick"] = true
	G.gear_owned["gloves"] = true
	G.gear_owned["sneakers"] = true
	org._burgle["otto"] = true
	org._build_people()
	org._build_shop()
	org._refresh_summary()
	print("Organisation Kleinteam: %d Einbrecher + Fahrer, Kosten %d €" % [org._selected_ids(false).size(), org._cost()])
	org._on_confirm()
	_step = 2


func _planung() -> void:
	var G = root.get_node("/root/Game")
	var pl = _main.current
	print("Planung: Team %s, Fahrer %s" % [str(pl.plans.keys()), G.driver.get("name", "?")])
	var plan := [
		{"t": "MOVE", "to": "aussen_eingang"},
		{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
		{"t": "OPEN", "on": "eingangstuer"},
		{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
		{"t": "TOOL", "tool": "lockpick", "on": "kasse"},
		{"t": "OPEN", "on": "kasse"},
		{"t": "TAKE", "loot": "kasse"},
		{"t": "MOVE", "cell": [8, 2]},
		{"t": "TOOL", "tool": "lockpick", "on": "safe"},
		{"t": "OPEN", "on": "safe"},
		{"t": "TAKE", "loot": "safe"},
		{"t": "CALL_CAR"},
		{"t": "MOVE", "to": "fluchtwagen", "board": true},
	]
	pl.plans["teo"] = plan.duplicate(true)
	if pl.plans.has("otto"):
		pl.plans["otto"] = [{"t": "MOVE", "to": "fluchtwagen", "board": true}]
	pl._on_changed()
	_step = 3


## Speichern, dann das Auswahlfenster öffnen und seinen Planknopf drücken.
func _ausfuehren() -> void:
	var cur = _main.current
	print("Vorschau: %s" % cur._res.get("status", "?"))
	# Die Ausführung läuft nur mit einer gespeicherten Planung. Dann öffnet sie das Auswahlfenster.
	cur._save_plan()
	cur.ausfuehren()
	var knopf := _erster_plan_knopf(root)
	if knopf == null:
		print("Kein Auswahlfenster mit Planknopf gefunden")
		quit(1)
		return
	knopf.pressed.emit()
	_step = 4


## Bilder bei Lauf 60 und 200, dann das Protokoll, sobald die Ausführung endet.
func _beobachten() -> void:
	var cur = _main.current
	# Bis die Ausführungsszene die Planung ersetzt, hat sie noch keine Simulation
	if cur.get("sim") == null:
		return
	_wait += 1
	if _wait == 60 or _wait == 200:
		root.get_texture().get_image().save_png(_out.path_join("exec3d_%d.png" % _wait))
		print("Bild %d gespeichert" % _wait)
	if _wait == 200:
		quit(0)
	if cur.sim.status != "RUNNING" or _wait > 4000:
		print("Ausführung beendet, Status: %s" % cur.sim.status)
		print("Protokoll:")
		for l in cur.sim.log_lines:
			print("  ", l)
		cur._on_result()
		_step = 5


func _auswertung() -> void:
	var G = root.get_node("/root/Game")
	var res: Dictionary = G.last_result
	print("Auswertung: %s, Auszahlung %d €, Fahndung +%d %%, Zeit %.0f s" % [res.get("status", "?"), int(res.get("schaetzung", 0)), int(res.get("heat", 0)), float(res.get("time", 0))])
	print("Geld vorher: %d €, nachher: %d €, Differenz: %d €" % [_money_before, G.money, G.money - _money_before])
	print("Fahndung %d %%, Tag %d %s" % [int(G.heat), G.day, G.clock_text()])
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join("spiel_auswertung_klein.png"))
	quit(0)


## Der Knopf im Auswahlfenster, der die gespeicherte Planung startet (nicht ausgegraut).
func _erster_plan_knopf(node: Node) -> Button:
	if node is Button and not node.disabled and node.get_parent() is BoxContainer:
		var eltern := node.get_parent().get_parent()
		if eltern is PopupPanel:
			return node
	for kind in node.get_children():
		var gefunden := _erster_plan_knopf(kind)
		if gefunden != null:
			return gefunden
	return null
