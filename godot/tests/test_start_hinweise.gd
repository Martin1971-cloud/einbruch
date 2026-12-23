extends SceneTree
## Hinweise beim Start: ohne Hinweise bleibt das Spiel ruhig, mit Hinweisen erscheint jeder Hinweis einmal.
## Aufruf: godot --headless --path godot --script res://tests/test_start_hinweise.gd
var _fails := 0
var _frames := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var G = root.get_node("/root/Game")
		G.new_game_in_slot(0, false)
		_check(not G.hints_enabled, "Ohne Hinweise: Schalter ist aus")
		_check(not G.hint_once("glas"), "Ohne Hinweise: kein Hinweis wird angezeigt")
		G.new_game_in_slot(0)
		_check(G.hints_enabled, "Standard: Hinweise sind an")
		_check(G.hint_once("glas"), "Mit Hinweisen: der erste Hinweis wird angezeigt")
		_check(not G.hint_once("glas"), "Mit Hinweisen: derselbe Hinweis kommt nur einmal")
		print("Fehler: %d" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
