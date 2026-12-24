extends SceneTree
## Haltepunkte an derselben Stelle stehen nebeneinander, damit die Nummern lesbar und anklickbar bleiben.
## Aufruf: godot --headless --path godot --script res://tests/test_marken_faecher.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var punkte := [Vector2(100, 100), Vector2(102, 100), Vector2(101, 101), Vector2(300, 100)]
	var orte := GridZeichnung.faechere_auf(punkte, 20.0)
	var getrennt := true
	for i in 3:
		for j in range(i + 1, 3):
			getrennt = getrennt and orte[i].distance_to(orte[j]) >= 19.9
	_check(getrennt, "Drei Marken an einer Stelle stehen nebeneinander")
	_check(orte[3] == punkte[3], "Eine einzelne Marke bleibt, wo sie ist")
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
