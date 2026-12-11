extends SceneTree
## Warten auf einen Meilenstein: Ilja wartet, bis die Haupttür offen ist, und geht erst danach hinein.
## Aufruf: godot --headless --path . --script res://tests/test_warte_auf.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var k: Dictionary = GameData.TARGETS.kiosk
	var teo: Dictionary = {}
	var ilja: Dictionary = {}
	for c in GameData.CREW:
		if c.id == "teo":
			teo = c.duplicate(true)
			teo["gear"] = []
		if c.id == "ilja":
			ilja = c.duplicate(true)
			ilja["gear"] = []
	var plans := {
		"teo": [
			{"t": "MOVE", "to": "aussen_eingang"},
			{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
			{"t": "OPEN", "on": "eingangstuer"},
			{"t": "CALL_CAR"},
			{"t": "MOVE", "to": "fluchtwagen", "board": true},
		],
		"ilja": [
			{"t": "MOVE", "to": "aussen_eingang"},
			{"t": "WARTE_AUF", "ms": "tuer_offen"},
			{"t": "MOVE", "to": "fluchtwagen", "board": true},
		],
	}
	print("Warten auf Meilenstein:")
	var res := Sim.preview(k, [teo, ilja], plans, GameData.car_now("limo", 85.0))
	var t_open := 0.0
	for s in res.segments.teo:
		if str(s.t) == "OPEN":
			t_open = float(s.end)
	var wartet: Dictionary = {}
	for s in res.segments.ilja:
		if str(s.t) == "WARTE_AUF":
			wartet = s
	_check(not wartet.is_empty(), "Ilja hat eine Warte-Aktion im Ablauf")
	_check(not wartet.is_empty() and float(wartet.end) >= t_open - 0.01, "Ilja geht erst weiter, wenn die Tür offen ist (Tür offen bei %.1f s, Ilja weiter bei %.1f s)" % [t_open, float(wartet.end) if not wartet.is_empty() else -1.0])
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
