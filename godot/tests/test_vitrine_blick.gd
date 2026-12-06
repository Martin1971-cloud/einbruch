extends SceneTree
## Richtung der Vitrinen: die Glasfront zeigt zur Mitte des Gebäudes, und zu jeder Richtung gibt es ein Bild
## für Korpus und Deckel. Ohne diese Prüfung steht eine Vitrine an der Wand mit der Front zur Wand.
## Aufruf: godot --headless --path . --script res://tests/test_vitrine_blick.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var mitte := Vector2(10.0, 10.0)
	_check(ExecWelt.vitrine_blick(Vector3(5, 0, 10), mitte) == "ost", "Vitrine westlich der Mitte zeigt nach Osten")
	_check(ExecWelt.vitrine_blick(Vector3(15, 0, 10), mitte) == "west", "Vitrine östlich der Mitte zeigt nach Westen")
	_check(ExecWelt.vitrine_blick(Vector3(10, 0, 2), mitte) == "sued", "Vitrine nördlich der Mitte zeigt nach Süden")
	_check(ExecWelt.vitrine_blick(Vector3(10, 0, 18), mitte) == "nord", "Vitrine südlich der Mitte zeigt nach Norden")
	for teil in ["korpus", "deckel"]:
		for richtung in ["west", "nord", "ost", "sued"]:
			var pfad: String = GameData.VITRINE_BILD[teil][richtung]
			_check(ResourceLoader.exists(pfad), "%s %s: Bild vorhanden" % [teil, richtung])
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
