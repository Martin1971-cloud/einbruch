extends SceneTree
## Klick auf eine Person im Grundriss: sie wird gewählt und ihr Menü bietet die Wartebefehle an.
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
		var G = root.get_node("/root/Game")
		G.reset()
		G.target_id = "kiosk"
		G.team = []
		for c in GameData.CREW:
			if c.id == "teo":
				var d: Dictionary = c.duplicate(true)
				d["gear"] = []
				G.team.append(d)
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		var p = _main.current
		p._on_person_click("teo")
		_check(p._active == "teo", "Klick auf Person wählt sie aus")
		var tuer := false
		var alarm := false
		for e in p._menu_entries:
			var t := str(e[1].get("t", ""))
			var ms := str(e[1].get("ms", ""))
			if t == "WARTE_AUF" and ms == "tuer_offen":
				tuer = true
			if t == "WARTE_AUF" and ms == "alarm_aus":
				alarm = true
		_check(tuer, "Personenmenü: Warten bis Tür offen wird angeboten")
		_check(alarm == p.target.has("panel"), "Personenmenü: Warten bis Alarm aus genau dann, wenn es ein Alarmpanel gibt")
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
		print("Fehler: %d" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
