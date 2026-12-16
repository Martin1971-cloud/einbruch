extends SceneTree
## Dauer im Aktionsmenü: Werkzeugzeit nach Widerstand und Geschick, Wachen nach Kampfsport.
var _fails := 0


func _init() -> void:
	var werkzeug := {"time": 10.0}
	_check(is_equal_approx(Sim.tool_secs(werkzeug, 0.0, 0.0), 10.0), "ohne Widerstand und Geschick: Werkzeugzeit")
	_check(is_equal_approx(Sim.tool_secs(werkzeug, 0.0, 100.0), 20.0), "doppelter Widerstand verdoppelt die Zeit")
	_check(is_equal_approx(Sim.tool_secs(werkzeug, 75.0, 0.0), 5.0), "Geschick 75 halbiert die Zeit")
	_check(is_equal_approx(Sim.tool_secs({"time": 0.1}, 150.0, 0.0), 0.5), "Mindestdauer ist eine halbe Sekunde")
	_check(is_equal_approx(Sim.wache_secs("knock", 0.0, 0.0), 6.0), "Wache klopfen ohne Kampfsport: 6 s")
	_check(is_equal_approx(Sim.wache_secs("chloroform", 50.0, 0.0), 4.0), "Chloroform: 4 s")
	_check(is_equal_approx(Sim.wache_secs("knock", 150.0, 0.0), 2.0), "Mindestdauer Klopfen: 2 s")
	_check(is_equal_approx(Sim.wache_secs("knock", 30.0, 80.0), 9.6), "stärkere Wache verlängert: 9,6 s")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
