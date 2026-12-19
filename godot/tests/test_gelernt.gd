extends SceneTree
## Nach einem Durchlauf sind die Beutegewichte des Ziels bekannt. Das bleibt im Spielstand erhalten,
## alte Stände ohne den Eintrag laden ohne Fehler und ohne gelernte Werte.
## Aufruf: godot --headless --path godot --script res://tests/test_gelernt.gd
var _fails := 0
var _frames := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames < 2:
		return false
	var G = root.get_node("/root/Game")
	G.reset()
	_check(G.gelernt.is_empty(), "Nach dem Start ist noch nichts gelernt")
	G.target_id = "kiosk"
	G.apply_result({"status": "GEFASST", "payout": 0, "heat": 0.0, "time": 0.0, "gefangen": []})
	_check(bool(G.gelernt.get("kiosk", false)), "Nach einem Durchlauf ist das Ziel gelernt")
	G._apply_save({"money": 1000, "gelernt": {"kiosk": true}})
	_check(bool(G.gelernt.get("kiosk", false)), "Der gelernte Stand kommt aus dem Spielstand zurück")
	G._apply_save({"money": 1000})
	_check(G.gelernt.is_empty(), "Alter Spielstand ohne Eintrag lädt mit leerem Lernstand")
	G.reset()
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
	return false
