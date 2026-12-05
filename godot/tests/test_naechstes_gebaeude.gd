extends SceneTree
## Nächstes Gebäude nach einem Erfolg: das erste freigeschaltete, das noch nicht gelungen ist. Ohne weiteres Gebäude bleibt das gewählte.
## Aufruf: godot --headless --path . --script res://tests/test_naechstes_gebaeude.gd
var _frames := 0
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 2:
		return false
	var G = root.get_node("/root/Game")
	G.reset()
	_check(G.naechstes_gebaeude() == "kiosk", "am Anfang der Kiosk (%s)" % G.naechstes_gebaeude())
	G.stufe["kiosk"] = 1
	G.target_id = "kiosk"
	_check(G.naechstes_gebaeude() == "kiosk", "nach dem Kiosk gibt es kein weiteres Gebäude: das zuletzt gewählte bleibt (%s)" % G.naechstes_gebaeude())
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
