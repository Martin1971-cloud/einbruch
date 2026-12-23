extends SceneTree
## Auffälligkeit der Fahrzeuge: skaliert die Hitze, ist erst nach einem Einbruch mit dem Wagen bekannt
## und bleibt im Spielstand erhalten.
## Aufruf: godot --headless --path godot --script res://tests/test_auffaelligkeit.gd
var _fails := 0
var _frames := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _heat(auff: float) -> float:
	var plan := {"teo": [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"}, {"t": "OPEN", "on": "eingangstuer"},
		{"t": "MOVE", "cell": [10, 2]}, {"t": "TOOL", "tool": "lockpick", "on": "kasse"}, {"t": "OPEN", "on": "kasse"}, {"t": "TAKE", "loot": "kasse"},
		{"t": "CALL_CAR"}, {"t": "MOVE", "to": "fluchtwagen", "board": true}]}
	var cfg := GameData.car_now("kombi", 85.0)
	cfg["auffaelligkeit"] = auff
	var s := Sim.create(GameData.TARGETS.kiosk, [GameData.CREW[2]], plan, cfg)
	var n := 0
	while s.status == "RUNNING" and n < 20000:
		s.step(Sim.DT)
		n += 1
	return float(s.result().heat)


func _process(_d: float) -> bool:
	_frames += 1
	if _frames < 2:
		return false
	var G = root.get_node("/root/Game")
	_check(GameData.auffaelligkeit_stufe(0.7) == "gering", "0,7 ist gering")
	_check(GameData.auffaelligkeit_stufe(1.0) == "mittel", "1,0 ist mittel")
	_check(GameData.auffaelligkeit_stufe(1.8) == "hoch", "1,8 ist hoch")
	for cid in GameData.CARS:
		_check(float(GameData.CARS[cid].get("auffaelligkeit", 0.0)) > 0.0, "Fahrzeug %s hat eine Auffälligkeit" % cid)
	var h1 := _heat(1.0)
	var h2 := _heat(2.0)
	_check(h1 > 0.0, "Der Einbruch erzeugt Hitze (%.2f)" % h1)
	_check(absf(h2 - 2.0 * h1) < 0.01, "Doppelte Auffälligkeit gibt doppelte Hitze (%.2f gegen %.2f)" % [h2, h1])
	G.reset()
	_check(G.car_gelernt.is_empty(), "Am Anfang ist kein Wagen bekannt")
	G.car_id = "kombi"
	G.apply_result({"status": "ENTKOMMEN", "payout": 0, "heat": 0.0, "time": 0.0, "gefangen": []})
	_check(bool(G.car_gelernt.get("kombi", false)), "Nach einem Einbruch mit dem Kombi ist er bekannt")
	_check(not bool(G.car_gelernt.get("sport", false)), "Der Sportwagen bleibt unbekannt")
	G._apply_save({"money": 5, "car_gelernt": {"sport": true}})
	_check(bool(G.car_gelernt.get("sport", false)), "Bekannte Wagen kommen aus dem Spielstand zurück")
	G._apply_save({"money": 5})
	_check(G.car_gelernt.is_empty(), "Alter Spielstand ohne Eintrag lädt leer")
	G.reset()
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
	return false
