extends SceneTree
## Der Kiosk ist für den ersten Einbruch sicher genug: eine Person kommt mit jedem Türwerkzeug ohne Alarm davon.
## Aufruf: godot --headless --path godot --script res://tests/test_kiosk_einstieg.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _lauf(werkzeug: String) -> Sim:
	var teo: Dictionary = {}
	for c in GameData.CREW:
		if c.id == "teo":
			teo = c.duplicate(true)
			teo["gear"] = ["gloves"]
	var plan := [
		{"t": "MOVE", "to": "aussen_eingang"},
		{"t": "TOOL", "tool": werkzeug, "on": "eingangstuer"},
		{"t": "OPEN", "on": "eingangstuer"},
		{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
		{"t": "TOOL", "tool": werkzeug, "on": "kasse"},
		{"t": "OPEN", "on": "kasse"},
		{"t": "TAKE", "loot": "kasse"},
		{"t": "MOVE", "cell": [8, 2]},
		{"t": "TOOL", "tool": werkzeug, "on": "safe"},
		{"t": "OPEN", "on": "safe"},
		{"t": "TAKE", "loot": "safe"},
		{"t": "CALL_CAR"},
		{"t": "MOVE", "to": "fluchtwagen", "board": true},
	]
	var s := Sim.create(GameData.TARGETS["kiosk"], [teo], {"teo": plan}, GameData.car_now("limo", 85.0))
	var n := 0
	while s.status == "RUNNING" and n < 20000:
		s.step(Sim.DT)
		n += 1
	return s


func _init() -> void:
	for w in ["lockpick", "schlosstecher", "crowbar", "hammer"]:
		var s := _lauf(w)
		_check(str(s.status).begins_with("ENTKOMMEN"), "%s: der Einbruch gelingt (%s)" % [w, s.status])
		_check(s.alarm_time < 0.0, "%s: kein Alarm" % w)
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
