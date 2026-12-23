extends SceneTree
## Pleite erst, wenn Bargeld und alles Verkäufliche zusammen nicht mehr für das günstigste Team reichen. Ein Stand,
## der trotz Verkäuflichem als pleite gespeichert wurde, ist nach dem Laden wieder spielbar.
## Aufruf: godot --headless --path . --script res://tests/test_pleite.gd
var _fails := 0
var _frames := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames != 2:
		return false
	var game: Node = root.get_node("/root/Game")
	game.reset()
	var knapp: int = game.min_job_cost() - 1
	game.money = knapp
	game.beute = [{"id": "kassette", "value": 6000, "kat": "bargeld"}]
	_check(game.verkaufswert() == 5400, "Beute zählt mit dem besten Hehlersatz (%d)" % game.verkaufswert())
	game.check_pleite()
	_check(not game.game_over, "Unverkaufte Beute: keine Pleite")
	_check(game.geldhinweis(knapp + 1).contains("Hehler"), "Hinweis nennt den Hehler")
	game._apply_save({"money": knapp, "beute": game.beute, "game_over": true, "game_over_reason": "pleite"})
	_check(not game.game_over and game.game_over_reason == "", "Falsch gesperrter Stand ist nach dem Laden frei")
	game._apply_save({"money": knapp, "game_over": true, "game_over_reason": "fahndung"})
	_check(game.game_over, "Fahndung bleibt Spielende")
	game.reset()
	game.money = knapp
	game.check_pleite()
	_check(game.game_over and game.game_over_reason == "pleite", "Nichts zu verkaufen: Pleite")
	game.reset()
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
