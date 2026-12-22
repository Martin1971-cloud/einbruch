extends SceneTree
## Klick auf eine Person im Grundriss: sie wird gewählt, ihr Menü hat die Feldaktionen und die Wartebefehle.
## Mehrere Personen auf einem Feld: Auswahl im Menü.
## Aufruf: godot --headless --path godot --script res://tests/test_personen_menue.gd
var _fails := 0
var _frames := 0
var _main: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_richte_team_ein()
	elif _frames == 6:
		var p = _main.current
		var tuer_cell := Vector2i(int(p.target.points.eingangstuer[0]), int(p.target.points.eingangstuer[1]))
		var start := Sim._v2i(root.get_node("/root/Game").team[0].start)
		p._on_person_click("teo", start)
		_pruefe_personenmenue(p)
		_pruefe_tuer_feld(p, tuer_cell)
		_pruefe_stapel(p, start)
		print("Fehler: %d" % _fails)
		quit(1 if _fails > 0 else 0)
	return false


## Spielstand: Kiosk, Teo und Lena im Team.
func _richte_team_ein() -> void:
	var G = root.get_node("/root/Game")
	G.reset()
	G.target_id = "kiosk"
	G.team = []
	for c in GameData.CREW:
		if c.id == "teo" or c.id == "lena":
			var d: Dictionary = c.duplicate(true)
			d["gear"] = []
			G.team.append(d)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_main.go("planner")


## Das Menü einer gewählten Person: Warten auf Tür und Alarm, kein Weg auf das eigene Feld.
func _pruefe_personenmenue(p) -> void:
	_check(p._active == "teo", "Klick auf Person wählt sie aus")
	var tuer := false
	var alarm := false
	var weg := false
	for e in p._menu_entries:
		var t := str(e[1].get("t", ""))
		var ms := str(e[1].get("ms", ""))
		if t == "WARTE_AUF" and ms == "tuer_offen":
			tuer = true
		if t == "WARTE_AUF" and ms == "alarm_aus":
			alarm = true
		if t == "MOVE" and p._weg_zielfeld(e[1]) == p._stand_after("teo").cell:
			weg = true
	_check(tuer, "Personenmenü: Warten bis Tür offen wird angeboten")
	_check(alarm == p.target.has("panel"), "Personenmenü: Warten bis Alarm aus genau dann, wenn es ein Alarmpanel gibt")
	_check(not weg, "Personenmenü: kein Weg auf das eigene Feld")
	var idx := -1
	for i in range(p._menu_entries.size()):
		if str(p._menu_entries[i][1].get("ms", "")) == "tuer_offen":
			idx = i
	if idx >= 0:
		p._on_menu_pick(idx)
	var plan: Array = p.plans["teo"]
	_check(not plan.is_empty() and plan[-1].t == "WARTE_AUF" and plan[-1].ms == "tuer_offen", "Auswahl schreibt WARTE_AUF in den Plan der Person")
	p._refresh_team()
	var hinweis := false
	for ch in p._team_box.get_children():
		if ch is Label and ch.text.contains("wartet auf"):
			hinweis = true
	_check(hinweis, "Teamkarte zeigt 'wartet auf' bei wartender Person")


## Auf dem Feld der Tür: Feldaktionen und Wartebefehl im selben Menü, Wartebefehl nur einmal.
func _pruefe_tuer_feld(p, tuer_cell: Vector2i) -> void:
	p._on_person_click("lena", tuer_cell)
	var n_tuer := 0
	var n_feld := 0
	for e in p._menu_entries:
		if str(e[1].get("ms", "")) == "tuer_offen":
			n_tuer += 1
		if str(e[1].get("t", "")) in ["TOOL", "OPEN", "BOARD", "POSTEN"]:
			n_feld += 1
	_check(n_tuer == 1, "Tür-Feld: Wartebefehl genau einmal im Personenmenü")
	_check(n_feld >= 1, "Tür-Feld: Feldaktionen auch im Personenmenü")


## Mehrere Personen auf einem Feld: Auswahlmenü mit allen Namen.
func _pruefe_stapel(p, start: Vector2i) -> void:
	p._on_stack_click(["teo", "lena"], start)
	var ids: Array = []
	for e in p._menu_entries:
		ids.append(str(e[1].get("id", "")))
	_check(ids == ["teo", "lena"], "Stapel: beide Personen stehen zur Auswahl")
	p._on_menu_pick(1)
	_check(p._active == "lena", "Stapel: Auswahl wählt die Person und öffnet ihr Menü")
