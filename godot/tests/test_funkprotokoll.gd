extends SceneTree
## Prüft: Das Funkprotokoll ist in der Ausführung zu, geht mit der ersten Meldung nach dem Beginn auf und bleibt danach, wie der Spieler es lässt.
## Aufruf: godot --headless --path . --script res://tests/test_funkprotokoll.gd

var _fehler := 0

func _check(ok: bool, was: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + was)
	if not ok:
		_fehler += 1

func _init() -> void:
	await process_frame
	var G = root.get_node("/root/Game")
	var daten = load("res://scripts/data.gd")
	var ui = load("res://scripts/ui/ui.gd")
	G.reset()
	G.hints_enabled = false
	G.team = [daten.CREW[0].duplicate(true)]
	G.car_id = "limo"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.go("planner")
	await process_frame
	main.go("execution", {"config": main.current._config()})
	await process_frame
	var p = main.current
	p.paused = true
	p.sim.log_lines.clear()
	p._funk_gemeldet = false
	ui.kopf_von(p._protokoll).button_pressed = false
	p.sim.log_lines.append("Beginn")
	p._sync()
	_check(not p._log.visible, "Zum Beginn ist das Protokoll zu")
	p.sim.log_lines.append("Funk eins")
	p._sync()
	_check(p._log.visible and p._log.text.contains("Funk eins"), "Die erste Meldung klappt es auf")
	ui.kopf_von(p._protokoll).button_pressed = false
	p.sim.log_lines.append("Funk zwei")
	p._sync()
	_check(not p._log.visible, "Zugeklappt bleibt es zu")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
