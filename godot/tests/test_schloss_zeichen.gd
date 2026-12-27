extends SceneTree
## Schlosszeichen im Grundriss: je Zustand eines Behälters ein eigenes Schloss, in der Legende erklärt.
## Aufruf: godot --headless --path . --script res://tests/test_schloss_zeichen.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	_check(SchlossZeichen.zustand_von({}) == "", "ohne Schloss kein Zeichen")
	_check(SchlossZeichen.zustand_von({"locked": true, "open": false}) == SchlossZeichen.ZU, "verschlossen")
	_check(SchlossZeichen.zustand_von({"locked": false, "open": false}) == SchlossZeichen.ENTRIEGELT, "entriegelt, noch zu")
	_check(SchlossZeichen.zustand_von({"locked": false, "open": true}) == SchlossZeichen.OFFEN, "offen")
	var formen := []
	for z in SchlossZeichen.FARBEN:
		var form := SchlossZeichen._buegel(Vector2.ZERO, 10.0, z)
		_check(not formen.has(form), "eigene Bügelform: %s" % z)
		formen.append(form)
		_check(Texte.t("plan.leg_schloss_" + z) != "plan.leg_schloss_" + z, "Legendentext: %s" % z)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
