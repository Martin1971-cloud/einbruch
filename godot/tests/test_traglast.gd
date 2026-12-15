extends SceneTree
## Traglast: die Formel und die Prüfung, dass der Kiosk mit jeder Einzelperson der Crew machbar bleibt.
var _fails := 0


func _init() -> void:
	_check(is_equal_approx(GameData.tragkraft_kg({"FORCE": 100}), 20.0), "Rosa (Stärke 100) trägt 20 kg")
	_check(is_equal_approx(GameData.tragkraft_kg({}), 5.0), "ohne Stärke trägt man 5 kg")
	_check(is_equal_approx(GameData.tragkraft_kg({"FORCE": 40}), 11.0), "Teodor (Stärke 40) trägt 11 kg")
	var gewicht := 0.0
	for l in GameData.TARGETS["kiosk"].loot:
		if not l.get("leer", false):
			gewicht += float(l.weight)
	for c in GameData.CREW:
		var kg := GameData.tragkraft_kg(c.get("skills", {}))
		_check(kg >= gewicht, "Kiosk (%.1f kg) ist mit %s allein machbar (Tragkraft %.1f kg)" % [gewicht, c.name, kg])
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
