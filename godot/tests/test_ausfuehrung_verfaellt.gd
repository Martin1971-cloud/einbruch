extends SceneTree
## Eine Planung gilt für einen Durchgang und nur für ihr Ziel: danach ist „Ausführung“ nicht mehr bereit.
## Aufruf: godot --headless --path . --script res://tests/test_ausfuehrung_verfaellt.gd

var _fehler := 0


func _check(ok: bool, was: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + was)
	if not ok:
		_fehler += 1


func _init() -> void:
	await process_frame
	var G = root.get_node("/root/Game")
	G.reset()
	var cfg := {"target": {"id": "kiosk"}}
	G.ausfuehrung_cfg = cfg
	_check(G.ausfuehrung_bereit(), "Mit Planung für das gewählte Ziel bereit")
	G.target_id = "kuriositaet"
	_check(not G.ausfuehrung_bereit(), "Für ein anderes Ziel nicht")
	G.target_id = "kiosk"
	G.apply_result({"status": "ENTKOMMEN", "time": 30.0})
	_check(not G.ausfuehrung_bereit() and G.ausfuehrung_cfg.is_empty(), "Nach dem Einbruch ist die Planung verbraucht")
	G.ausfuehrung_cfg = cfg
	G.reset()
	_check(G.ausfuehrung_cfg.is_empty(), "Ein neues Spiel übernimmt keine Planung")
	var daten = load("res://scripts/data.gd")
	_check(daten.police_text({"id": "ohne_eintrag"}, false) == "1 Min.", "Ohne Spanne steht nur eine Zahl bei der Polizeizeit")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
