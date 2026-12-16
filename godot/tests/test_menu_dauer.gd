extends SceneTree
## Dauer im Aktionsmenü: Werkzeugzeit nach Widerstand und Geschick, nie unter einer halben Sekunde.
var _fails := 0


func _init() -> void:
	var werkzeug := {"time": 10.0}
	_check(is_equal_approx(Sim.tool_secs(werkzeug, 0.0, 0.0), 10.0), "ohne Widerstand und Geschick: Werkzeugzeit")
	_check(is_equal_approx(Sim.tool_secs(werkzeug, 0.0, 100.0), 20.0), "doppelter Widerstand verdoppelt die Zeit")
	_check(is_equal_approx(Sim.tool_secs(werkzeug, 75.0, 0.0), 5.0), "Geschick 75 halbiert die Zeit")
	_check(is_equal_approx(Sim.tool_secs({"time": 0.1}, 150.0, 0.0), 0.5), "Mindestdauer ist eine halbe Sekunde")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
