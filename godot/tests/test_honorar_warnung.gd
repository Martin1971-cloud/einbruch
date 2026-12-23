extends SceneTree
## Verlustwarnung im Planer: Sie greift, wenn der erwartete Erlös die Kosten (Honorare und Wagen) nicht deckt.
## Aufruf: godot --headless --path godot --script res://tests/test_honorar_warnung.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _initialize() -> void:
	_check(GameData.verlustgefahr(1000, 2000), "Erlös unter den Kosten: Warnung")
	_check(not GameData.verlustgefahr(3000, 2000), "Erlös über den Kosten: keine Warnung")
	_check(not GameData.verlustgefahr(2000, 2000), "Erlös gleich Kosten: keine Warnung (kein Verlust)")
	_check(GameData.verlustgefahr(0, 1), "Keine Beute bei laufenden Kosten: Warnung")
	for k in ["plan.honorar_warnung"]:
		_check(Texte.t(k) != k, "Text vorhanden: %s" % k)
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
