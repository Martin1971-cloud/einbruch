extends SceneTree
## Warten im Spiel: Ilja wartet, bis Teodor die Haupttür geöffnet hat. Gespeichert, über das Auswahlfenster gestartet,
## bis zum Ende gelaufen. Ilja darf nicht eher ins Gebäude als die Tür offen ist.
## Aufruf: godot --headless --path . --script res://tests/test_warten_spiel.gd
var _fails := 0
var _frames := 0
var _main: Node
var _G: Node
var _cur: Node = null


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _finde(n: Node, klasse: String) -> Array:
	var out: Array = []
	if n.get_class() == klasse:
		out.append(n)
	for c in n.get_children():
		out.append_array(_finde(c, klasse))
	return out


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_richte_ein()
	elif _frames == 6:
		_plane_warten()
	elif _frames == 8:
		_waehle_plan_aus()
	elif _frames == 10:
		_pruefe_start()
	elif _cur != null and not _cur.finished and _frames < 60000:
		_simuliere()
	elif _cur != null and _cur.finished:
		_pruefe_ende()
	return false


## Spielstand: Kiosk, Teo und Ilja im Team, alle Werkzeuge, Limo als Fluchtwagen.
func _richte_ein() -> void:
	_G = root.get_node("/root/Game")
	_G.reset()
	_G.setze_ermittlung("kiosk", 1)
	for tid in GameData.TOOLS:
		_G.tools_owned[tid] = true
	_G.money = 30000
	_G.target_id = "kiosk"
	_G.team = []
	for c in GameData.CREW:
		if c.id in ["teo", "ilja"]:
			var d: Dictionary = c.duplicate(true)
			d["gear"] = []
			_G.team.append(d)
	_G.car_id = "limo"
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_main.go("planner")


## Ilja wartet, bis Teodor die Haupttür geöffnet hat, und geht erst dann ins Gebäude. Speichern.
func _plane_warten() -> void:
	var p = _main.current
	p._on_example()
	p.plans["ilja"] = [
		{"t": "MOVE", "to": "aussen_eingang"},
		{"t": "WARTE_AUF", "ms": "tuer_offen"},
		{"t": "MOVE", "cell": [8, 6]},
		{"t": "MOVE", "to": "fluchtwagen", "board": true},
	]
	p._on_changed()
	p._plan_name.text = "Warten"
	p._save_plan()
	_check(_G.saved_plans.get("kiosk", []).size() == 1, "Planung mit Warten ist gespeichert")
	p._ask_plan_for_execution()


## Im Auswahlfenster die Planung „Warten“ wählen.
func _waehle_plan_aus() -> void:
	for pop in _finde(root, "PopupPanel"):
		for b in _finde(pop, "Button"):
			if (b as Button).text.begins_with("Warten"):
				(b as Button).pressed.emit()


func _pruefe_start() -> void:
	_cur = _main.current
	_check(_cur.get("sim") != null, "Ausführung startet")


func _simuliere() -> void:
	for _k in range(40):
		if _cur.finished:
			break
		_cur._process(4.0)


## Ende: Team entkommt, Ilja wartet bis zur offenen Tür, alle sitzen im Auto.
func _pruefe_ende() -> void:
	print("Ende:")
	_check(_cur.sim.status == "ENTKOMMEN", "Team entkommt (%s)" % _cur.sim.status)
	var tuer_offen := -1.0
	var weiter := -1.0
	for c in _cur.sim.crew:
		for seg in c.segments:
			# Die Haupttür ist der erste Öffnen-Schritt im Plan (vor Kasse und Safe)
			if str(seg.t) == "OPEN" and (tuer_offen < 0.0 or float(seg.end) < tuer_offen):
				tuer_offen = float(seg.end)
			if c.id == "ilja" and str(seg.t) == "WARTE_AUF":
				weiter = float(seg.end)
	_check(weiter >= tuer_offen - 0.01 and tuer_offen >= 0.0, "Ilja geht erst weiter, wenn die Tür offen ist (offen %.1f s, weiter %.1f s)" % [tuer_offen, weiter])
	for c in _cur.sim.crew:
		_check(c.im_auto, "%s sitzt im Fluchtauto" % c.name)
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
