extends SceneTree
## Raumseite der Möbel mit Wandbild: steht ein Möbel an mehreren Wänden, zeigt die Seite zum Raum
## von der Wand an seiner langen Seite weg. Sonst wird das Bild um 90 Grad gedreht und steht als dünne Scheibe im Raum.
## Aufruf: godot --headless --path . --script res://tests/test_moebel_front.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var t: Dictionary = GameData.TARGETS.kuriositaet
	# Regal Nr. 2 an der Nordwand (Zeile 1, Felder 3 und 4): auch die Westwand berührt es, die lange Seite liegt an der Nordwand
	var regal := [3 * Sim.SUB, 1 * Sim.SUB, 5 * Sim.SUB, 2 * Sim.SUB]
	_check(ExecWelt.moebel_front(t, regal) == Vector2i(0, 1), "Regal an der Nordwand zeigt nach Süden in den Raum")
	# Einzelnes Möbel an der Westwand: die Raumseite zeigt nach Osten
	var westen := [3 * Sim.SUB, 2 * Sim.SUB, 4 * Sim.SUB, 3 * Sim.SUB]
	_check(ExecWelt.moebel_front(t, westen) == Vector2i(1, 0), "Möbel an der Westwand zeigt nach Osten in den Raum")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
