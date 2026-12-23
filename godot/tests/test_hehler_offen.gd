extends SceneTree
## Hehler sind von Anfang an offen: auch ohne Beute kommt man zum Hehler-Bildschirm (dort steht dann der Hinweis).
var _fails := 0
var _frames := 0
var _main: Node


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var game = root.get_node("/root/Game")
		game.reset()
		game.beute = []
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("town")
	if _frames == 4:
		var game = root.get_node("/root/Game")
		_check(game.beute.is_empty(), "Test startet ohne Beute")
		_main.current._select("hehler_bar")
	if _frames == 6:
		_check(_main.current.get_script().resource_path.ends_with("hehler.gd"), "Ohne Beute öffnet der Klick auf einen Hehler trotzdem den Hehler-Bildschirm")
		print("Fehler: %d" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
