extends SceneTree
## Prüft die Reihenfolge der Gebäude: jeder Erfolg schaltet das nächste frei, und jedes Gebäude der Reihenfolge hat einen Ort auf dem Stadtplan.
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
	var G = root.get_node("/root/Game")
	var vorher_stufe: Dictionary = G.stufe.duplicate()
	var vorher_frei: Dictionary = G.unlocked.duplicate()
	var vorher_ziel: String = G.target_id
	G.stufe = {"kiosk": 1}
	G.unlocked = {"kiosk": true}
	G._schalte_naechste_frei()
	_check(G.unlocked.get("kuriositaet", false), "nach dem Kiosk ist der Kuriositätenladen freigeschaltet")
	G.target_id = "kiosk"
	_check(G.naechstes_gebaeude() == "kuriositaet", "das nächste Ziel nach dem Kiosk ist der Kuriositätenladen")
	G.stufe = {"kiosk": 1, "kuriositaet": 1}
	_check(G.naechstes_gebaeude() == "kiosk", "ist alles gelungen, bleibt das zuletzt gewählte Ziel")
	for id in GameData.ORDER:
		var k: Array = GameData.TARGETS[id].karte
		_check(k.size() == 2 and float(k[0]) >= 0.0 and float(k[0]) <= 1.0 and float(k[1]) >= 0.0 and float(k[1]) <= 1.0, "%s hat einen Ort auf dem Stadtplan" % id)
	G.stufe = vorher_stufe
	G.unlocked = vorher_frei
	G.target_id = vorher_ziel
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
