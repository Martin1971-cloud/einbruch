extends SceneTree
## Dreierteam am Kiosk (Teodor, Ilja, Rosa): Planung speichern, über das Auswahlfenster ausführen, bis zum Ende laufen lassen.
## Alle drei müssen vorher im Auto sitzen und am Ende entkommen.
## Aufruf: godot --headless --path . --script res://tests/test_spieltest_dreier.gd
var _fails := 0
var _frames := 0
var _main: Node
var _G: Node
var _cur: Node = null


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


## Schaltfläche mit diesem Text in einem offenen Auswahlfenster (die Fenster liegen als eigene PopupPanel-Knoten).
func _knopf_im_fenster(text: String) -> Button:
	for pop in _finde(root, "PopupPanel"):
		for b in _finde(pop, "Button"):
			if (b as Button).text.begins_with(text):
				return b
	return null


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
		_G = root.get_node("/root/Game")
		_G.reset()
		_G.setze_ermittlung("kiosk", 1)
		for tid in GameData.TOOLS:
			_G.tools_owned[tid] = true
		_G.money = 30000
		_G.target_id = "kiosk"
		_G.team = []
		for c in GameData.CREW:
			if c.id in ["teo", "ilja", "rosa"]:
				var d: Dictionary = c.duplicate(true)
				d["gear"] = []
				_G.team.append(d)
		_G.car_id = "limo"
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		var p = _main.current
		print("Planung:")
		p._on_example()
		_check(p._problems.is_empty(), "Beispielplan ohne Fehler in der Vorschau")
		p._plan_name.text = "Dreierteam"
		p._save_plan()
		_check(_G.saved_plans.get("kiosk", []).size() == 1, "Planung ist gespeichert")
		p._ask_plan_for_execution()
	elif _frames == 8:
		print("Auswahl:")
		var knopf := _knopf_im_fenster("Dreierteam")
		_check(knopf != null and not knopf.disabled, "gespeicherte Planung ist wählbar")
		if knopf != null:
			knopf.pressed.emit()
	elif _frames == 10:
		_cur = _main.current
		_check(_cur.get("sim") != null, "Ausführung startet")
	elif _cur != null and not _cur.finished and _frames < 60000:
		for _k in range(40):
			if _cur.finished:
				break
			_cur._process(4.0)
	elif _cur != null and _cur.finished:
		print("Ende:")
		_check(_cur.sim.status == "ENTKOMMEN", "Team entkommt (%s)" % _cur.sim.status)
		for c in _cur.sim.crew:
			_check(c.im_auto, "%s sitzt im Fluchtauto" % c.name)
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
