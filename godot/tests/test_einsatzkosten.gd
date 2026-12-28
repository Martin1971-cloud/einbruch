extends SceneTree
## Team und Fluchtwagen werden erst beim Start der Ausführung bezahlt: Planen kostet nichts, auch mehrmals.
## Aufruf: godot --headless --path . --script res://tests/test_einsatzkosten.gd
var _fails := 0
var _f := 0
var _main: Node
var _game: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_f += 1
	if _f == 2:
		_game = root.get_node("/root/Game")
		_game.reset()
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
	elif _f == 4:
		_game.setze_ermittlung("kiosk", 1)
		_game.car_id = "limo"
		var vorher: int = _game.money
		for i in range(2):
			_main.go("organisation")
			_waehle(["mira", "otto"])
			_main.current._on_confirm()
		_check(_main.current.has_method("ausfuehren"), "Planung ist geöffnet")
		_check(_game.money == vorher, "Zweimal planen kostet nichts (%d, vorher %d)" % [_game.money, vorher])
		var kosten: int = _game.einsatzkosten()
		_game.money = kosten - 1
		_check(not _game.bezahle_einsatz() and _game.money == kosten - 1, "Ohne genug Geld startet nichts")
		_game.money = vorher
		_check(_game.bezahle_einsatz() and _game.money == vorher - kosten, "Beim Start werden %d € bezahlt" % kosten)
		_game.reset()
		print("Fehler: %d" % _fails)
		quit(1 if _fails > 0 else 0)
		return true
	return false


func _waehle(ids: Array) -> void:
	for id in ids:
		_main.current._selected[id] = true
