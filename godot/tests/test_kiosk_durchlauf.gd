extends SceneTree
## Vollständiger Spieldurchlauf im Kiosk "Zum Anker" nach dem Umbau der Einrichtung:
## Einstieg, Kasse, Wertschrank, Rückzug. Jeder Schritt muss gelingen: Ein fehlender Weg,
## ein Werkzeug- oder Öffnungsfehler zählt als Fehler. Dekorationen liegen auf dem Weg
## nicht im Weg, deshalb ist der Weg zu jeder Bedienstelle mitgeprüft.
## Aufruf: godot --headless --path . --script res://tests/test_kiosk_durchlauf.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _team(ids: Array) -> Array:
	var out := []
	for c in GameData.CREW:
		if ids.has(c.id):
			var d: Dictionary = c.duplicate(true)
			d["gear"] = ["gloves"]
			out.append(d)
	return out


func _lauf(plan: Array) -> Sim:
	var sim := Sim.create(GameData.TARGETS["kiosk"], _team(["teo"]), {"teo": plan.duplicate(true)}, GameData.car_now("limo", 85.0))
	var n := 0
	while sim.status == "RUNNING" and n < 20000:
		sim.step(Sim.DT)
		n += 1
	return sim


func _init() -> void:
	print("Vollständiger Durchlauf:")
	var plan: Array = [
		{"t": "MOVE", "to": "aussen_eingang"},
		{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
		{"t": "OPEN", "on": "eingangstuer"},
		# Theke: Kasse steht auf (11,2), Zugang von Westen über (10,2)
		{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
		{"t": "TOOL", "tool": "lockpick", "on": "kasse"},
		{"t": "OPEN", "on": "kasse"},
		{"t": "TAKE", "loot": "kasse"},
		# Wertschrank an der Nordwand (8,1), Zugang von Süden über (8,2)
		{"t": "MOVE", "cell": [8, 2]},
		{"t": "TOOL", "tool": "lockpick", "on": "safe"},
		{"t": "OPEN", "on": "safe"},
		{"t": "TAKE", "loot": "safe"},
		{"t": "CALL_CAR"},
		{"t": "MOVE", "to": "fluchtwagen", "board": true},
	]
	var sim := _lauf(plan)
	_check(sim.status != "RUNNING", "Lauf ist zu Ende (%s)" % sim.status)
	_check(str(sim.status).begins_with("ENTKOMMEN"), "Der Einbruch gelingt (%s)" % sim.status)
	_check(not sim.log_lines.any(func(l): return "ALARM" in str(l)), "Kein Alarm während des ganzen Durchlaufs")
	# Nach dem Abtransport steht die Beute auf DELIVERED, vorher auf CARRIED: beides heißt genommen.
	for lid in ["kasse", "safe"]:
		var zustand: String = sim.loot[lid].state
		_check(zustand == "CARRIED" or zustand == "DELIVERED", "%s ist genommen (%s)" % [lid, zustand])
	_check(not sim.beute_mitgenommen.is_empty(), "Es liegt Beute in der Tasche (%d Stück)" % sim.beute_mitgenommen.size())

	print("Fehlschläge:")
	var fehler := []
	for sg in sim.crew[0].get("segments", []):
		if str(sg.get("fail", "")) != "" and str(sg.t) != "TAKE":
			fehler.append("%s: %s" % [sg.t, sg.fail])
	_check(fehler.is_empty(), "Wege, Werkzeug und Öffnen schlagen nie fehl %s" % str(fehler))

	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
