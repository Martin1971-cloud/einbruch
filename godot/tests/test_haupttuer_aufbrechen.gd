extends SceneTree
## Eine aufgebrochene Haupttür zählt wie eine geöffnete: Meilenstein in der Planung und Zutritt in der Auswertung.
## Aufruf: godot --headless --path . --script res://tests/test_haupttuer_aufbrechen.gd

var _fehler := 0


func _check(ok: bool, was: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + was)
	if not ok:
		_fehler += 1


func _init() -> void:
	await process_frame
	var G = root.get_node("/root/Game")
	var daten = load("res://scripts/data.gd")
	G.reset()
	G.hints_enabled = false
	G.team = [daten.CREW[0].duplicate(true)]
	G.car_id = "limo"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.go("planner")
	await process_frame
	var p = main.current
	var id: String = G.team[0].id
	p.plans = {id: [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "TOOL", "tool": "crowbar", "on": "eingangstuer"}]}
	var cfg: Dictionary = p._config()
	var res: Dictionary = load("res://scripts/sim.gd").preview(cfg.target, cfg.team, cfg.plans, cfg.car, cfg.karte)
	_check(res.events.any(func(e): return e.get("oeffnet_haupttuer", false) and e.ok), "Das Aufbrechen zählt als Zutritt")
	_check(p._meilensteine(res).any(func(m): return m.get("ms", "") == "tuer_offen"), "Die Planung zeigt den Meilenstein „Tür offen“")
	_check(p._tuer_wird_geoeffnet(), "Andere können auf die offene Tür warten")
	_check(daten.oeffnet_haupttuer({"t": "OPEN", "on": "eingangstuer"}), "Öffnen von Hand zählt weiter")
	_check(not daten.oeffnet_haupttuer({"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"}), "Der Dietrich allein öffnet nicht")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
