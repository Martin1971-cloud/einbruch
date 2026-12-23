extends SceneTree
## Traglast: ein Fahrer trägt Beute nur, wenn er auch einbricht (Haken „auch einbrechen“). Dann steht er im Team und zählt mit.
var _fails := 0
var _frames := 0


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_run()
	return false


func _run() -> void:
	var game = root.get_node("/root/Game")
	var otto := _crew("otto")
	var teo := _crew("teo")
	var planer = load("res://scripts/screens/planner_daten.gd").new()
	# Otto nur als Fahrer, nicht einbrechend: nicht im Team, also keine Traglast
	game.driver = otto.duplicate(true)
	game.team = []
	_check(is_equal_approx(planer._traglast_team(), 0.0), "Fahrer ohne Einbruch trägt nichts")
	# Otto fährt und bricht auch ein: er steht im Team und zählt mit
	game.team = [otto.duplicate(true)]
	_check(is_equal_approx(planer._traglast_team(), GameData.tragkraft_kg(otto.skills)), "Fahrer mit Haken „auch einbrechen“ zählt mit")
	# Zusammen mit einer Einbrecherin: beide Traglasten addieren sich
	game.team = [otto.duplicate(true), teo.duplicate(true)]
	_check(is_equal_approx(planer._traglast_team(), GameData.tragkraft_kg(otto.skills) + GameData.tragkraft_kg(teo.skills)), "Fahrer und Einbrecher addieren sich")
	planer.free()
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _crew(id: String) -> Dictionary:
	for c in GameData.CREW:
		if c.id == id:
			return c
	return {}


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
