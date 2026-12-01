extends SceneTree
## Vordere Wand: nur Wandpunkte zwischen Kamera und Figur verdecken, und nur nah an der Sichtlinie.
## Aufruf: godot --headless --path . --script res://tests/test_vordere_wand.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var kamera := Vector3(5, 10, 0)
	var figur := Vector3(5, 1, 10)
	var radius := 0.8
	_check(GameData.ausschnitt_grad(Vector3(5, 5.5, 5), kamera, figur, radius) > 0.9, "Wand auf der Sichtlinie verdeckt voll")
	_check(GameData.ausschnitt_grad(Vector3(0, 5, 5), kamera, figur, radius) == 0.0, "Wand weit abseits verdeckt nichts")
	_check(GameData.ausschnitt_grad(Vector3(5, 1, 12), kamera, figur, radius) == 0.0, "Wand hinter der Figur verdeckt nichts")
	var randnah := GameData.ausschnitt_grad(Vector3(5 + radius * 0.5, 5.5, 5), kamera, figur, radius)
	_check(randnah > 0.0 and randnah < 0.9, "Rand des Ausschnitts ist weich (%.2f)" % randnah)
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
