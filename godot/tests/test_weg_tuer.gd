extends SceneTree
## Prüft: Ein Walk-Eintrag, dessen Weg durch eine noch verschlossene Tür führt, ist gesperrt und nennt die Tür.
## Liegt die Person schon außen neben der Tür, bleibt der Eintrag für Felder innen gesperrt, bis die Tür offen ist.
## Aufruf: godot --headless --path godot --script res://tests/test_weg_tuer.gd
var _fails := 0
var _frames := 0
var _main: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _walk_eintrag(p, cell: Vector2i) -> Array:
	p._on_map_click(cell)
	for e in p._menu_entries:
		if str(e[1].get("t", "")) == "MOVE":
			return e
	return []


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var G = root.get_node("/root/Game")
		G.reset()
		G.intel["kiosk"] = 1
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
		p._active = "teo"
		# Ohne Aktion steht die Person am Wagen, wo sie startet: keine Warnung beim Öffnen
		_check(not p._nicht_am_wagen().is_empty(), "ohne Einsteigen: Warnung „steigt nicht ins Fluchtwagen ein“")
		# Ohne Plan steht die Person am Fluchtwagen: innen liegt die verschlossene Eingangstür dazwischen
		var innen := _walk_eintrag(p, Vector2i(8, 7))
		_check(not innen.is_empty() and not bool(innen[2]), "innen hinter der verschlossenen Tür ist gesperrt")
		_check(str(innen[0]).contains("Eingangstür") or str(innen[0]).contains("erst die Tür"), "der Eintrag nennt die Tür")
		# Die Annäherung an die Tür geht von außen, nicht durch die verschlossene Tür nach innen
		_check(p._neighbor_of(Vector2i(8, 8), Vector2i(4, 7)) == Vector2i(8, 9), "Annäherung an die Tür ist außen (8, 9)")
		# Außen neben der Tür ist frei
		var aussen := _walk_eintrag(p, Vector2i(8, 9))
		_check(not aussen.is_empty() and bool(aussen[2]), "außen neben der Tür bleibt frei")
		# Nach dem Weg nach außen, dem Entriegeln und dem Öffnen ist der Weg innen frei
		p._add("teo", {"t": "MOVE", "cell": [8, 9]})
		p._add("teo", {"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"})
		p._add("teo", {"t": "OPEN", "on": "eingangstuer"})
		p._on_changed()
		var nach := _walk_eintrag(p, Vector2i(8, 7))
		_check(not nach.is_empty() and bool(nach[2]), "nach dem Öffnen ist der Weg innen frei")
		# Ein Klick aufs Wagenfeld (Gehen per Zelle, nicht per Einsteigen) beendet den Plan am Wagen
		var wagen = p.target.points.fluchtwagen
		p._add("teo", {"t": "MOVE", "cell": [int(wagen[0]), int(wagen[1])]})
		_check(not p._nicht_am_wagen().is_empty(), "Gehen aufs Wagenfeld ist noch kein Einsteigen")
		p._add("teo", {"t": "MOVE", "to": "fluchtwagen", "board": true})
		_check(p._nicht_am_wagen().is_empty(), "Einsteigen beendet den Plan am Wagen")
		# Ein Feld neben dem Wagen zählt ebenso: die Simulation gilt dort als geflohen
		p._add("teo", {"t": "MOVE", "cell": [int(wagen[0]), int(wagen[1]) - 1]})
		_check(not p._nicht_am_wagen().is_empty(), "Gehen neben den Wagen ist kein Einsteigen")
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
