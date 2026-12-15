extends SceneTree
## Traglast: die Formel und die Prüfung, dass der Kiosk mit jeder Einzelperson der Crew machbar bleibt.
var _fails := 0


func _init() -> void:
	_check(is_equal_approx(GameData.tragkraft_kg({"FORCE": 100}), 18.0), "Rosa (Stärke 100) trägt 18 kg")
	_check(is_equal_approx(GameData.tragkraft_kg({}), 5.0), "ohne Stärke trägt man 5 kg")
	_check(is_equal_approx(GameData.tragkraft_kg({"FORCE": 40}), 10.2), "Teodor (Stärke 40) trägt 10,2 kg")
	var gewicht := 0.0
	for l in GameData.TARGETS["kiosk"].loot:
		if not l.get("leer", false):
			gewicht += float(l.weight)
	for c in GameData.CREW:
		var kg := GameData.tragkraft_kg(c.get("skills", {}))
		_check(kg >= gewicht, "Kiosk (%.1f kg) ist mit %s allein machbar (Tragkraft %.1f kg)" % [gewicht, c.name, kg])
	# Kuro-Laden: keine Einzelperson trägt die ganze Beute, zwei Personen können sie zusammen tragen
	var kuro: Dictionary = GameData.TARGETS["kuriositaet"]
	var kuro_gewicht := 0.0
	for l in kuro.loot:
		if not l.get("leer", false):
			kuro_gewicht += float(l.weight)
	var kraefte: Array = []
	for c in GameData.CREW:
		if not c.get("driver", false):
			kraefte.append(GameData.tragkraft_kg(c.get("skills", {})))
	kraefte.sort()
	kraefte.reverse()
	_check(kraefte[0] < kuro_gewicht, "Kuro-Laden (%.1f kg): keine Einzelperson trägt alles (stärkste %.1f kg)" % [kuro_gewicht, kraefte[0]])
	_check(kraefte[0] + kraefte[1] >= kuro_gewicht, "Kuro-Laden: die zwei stärksten Burglars zusammen (%.1f kg) tragen alles" % (kraefte[0] + kraefte[1]))
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
