extends SceneTree
## Prüft den Geld-Hinweis: Er erscheint, wenn das Geld für die Kosten eines Einbruchs nicht reicht, und sonst nicht.
## Aufruf: godot --headless --path . --script res://tests/test_geldhinweis.gd
var _fails := 0
var _frames := 0
var _game: Node
var _geld_vorher := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_game = root.get_node("/root/Game")
		_geld_vorher = _game.money
		_game.money = 1000
		_check(_game.geldhinweis(1000) == "", "Geld reicht: kein Hinweis")
		_check(_game.geldhinweis(400) == "", "Geld reicht reichlich: kein Hinweis")
		_game.money = 300
		var hinweis: String = _game.geldhinweis(1000)
		_check(hinweis != "", "Geld zu knapp: Hinweis")
		_check(hinweis == Texte.t("geld.zu_knapp") % [1000, 300], "Geld zu knapp: Hinweis nennt Kosten und Geld")
		_game.money = _geld_vorher
		print("Ergebnis: %s" % ("ok" if _fails == 0 else "%d Fehler" % _fails))
		quit(1 if _fails > 0 else 0)
	return false
