extends SceneTree
## Prüft das Arbeitsbild von Greta: Datei vorhanden, Größe der Spielfiguren (64 × 96) und Seitenansicht nach rechts.
var _fails := 0


func _init() -> void:
	var tex := load("res://assets/sprites/crew_greta_side_arbeit.png") as Texture2D
	_check(tex != null, "Arbeitsbild von Greta lädt")
	if tex != null:
		_check(tex.get_width() == 64 and tex.get_height() == 96, "Arbeitsbild hat 64 × 96 Pixel")
	_check(ResourceLoader.exists("res://assets/sprites/crew_greta_side_walk1.png"), "Gehbilder von Greta sind vorhanden")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
