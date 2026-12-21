extends SceneTree
## Prüft den Game-Over-Bildschirm: Bei einer Pleite gibt es den Knopf „Spielstand laden“ neben „Neues Spiel“.
## Aufruf: godot --headless --path . --script res://tests/test_gameover_laden.gd
var _fails := 0
var _frames := 0
var _spielende: Control
var _grund_vorher := ""


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var game: Node = root.get_node("/root/Game")
		_grund_vorher = game.game_over_reason
		game.game_over_reason = "pleite"
		_spielende = load("res://scripts/screens/gameover.gd").new()
		root.add_child(_spielende)
	elif _frames == 4:
		var beschriftungen := _beschriftungen(_spielende)
		_check(beschriftungen.has(Texte.t("spielende.laden")), "Knopf „Spielstand laden“ ist da")
		_check(beschriftungen.has(Texte.t("spielende.neu")), "Knopf „Neues Spiel“ ist weiter da")
		root.get_node("/root/Game").game_over_reason = _grund_vorher
		print("Ergebnis: %s" % ("ok" if _fails == 0 else "%d Fehler" % _fails))
		quit(1 if _fails > 0 else 0)
	return false


## Alle Texte der Schaltflächen im Bildschirm, rekursiv
func _beschriftungen(knoten: Node) -> Array:
	var out: Array = []
	for k in knoten.get_children():
		if k is Button:
			out.append(k.text)
		out.append_array(_beschriftungen(k))
	return out
