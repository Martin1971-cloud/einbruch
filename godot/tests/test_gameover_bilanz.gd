extends SceneTree
## Prüft die Bilanz auf dem Spielende: die Summe sind die echten Verkaufserlöse, nicht die Schätzungen im Journal.
var _fails := 0
var _frames := 0


func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_run()
	return false


func _run() -> void:
	var game = root.get_node("/root/Game")
	game.reset()
	game.journal = [{"status": "ENTKOMMEN", "auszahlung": 9999}]
	game.erloes = 1234
	var screen = load("res://scripts/screens/gameover.gd").new()
	var text: String = screen._bilanz()
	_check(text.contains(GameData.geld(1234)), "Bilanz zeigt die echten Verkaufserlöse")
	_check(not text.contains(GameData.geld(9999)), "Bilanz zeigt keine Schätzung aus dem Journal")
	game.journal = []
	_check(screen._bilanz() == Texte.t("gameover.noch_kein"), "Ohne Einbrüche steht der Hinweis")
	screen.free()
	game.reset()
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
