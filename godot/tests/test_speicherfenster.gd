extends SceneTree
## Prüft das Speicherfenster der Planung: Namensvorschlag, Enter, Nachfrage vor dem Überschreiben, Laden aus der Liste.
## Aufruf: godot --headless --path . --script res://tests/test_speicherfenster.gd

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
	var f = p._ablage
	f.oeffne(p._namensvorschlag())
	_check(f.feld.text.ends_with("1") and f.feld.has_selection(), "Vorschlag steht markiert im Feld (%s)" % f.feld.text)
	_check(not f.liste.visible and f.laden_knopf.disabled, "Ohne Speicherstand gibt es nichts zu laden")
	f.feld.text = "Nachts"
	f.feld.text_submitted.emit(f.feld.text)
	_check(f.liste.item_count == 1 and f.liste.get_item_text(0) == "Nachts", "Enter speichert unter dem Namen")
	f.oeffne(p._namensvorschlag())
	_check(f.feld.text == "Nachts", "Danach wird derselbe Name vorgeschlagen")
	p.plans[G.team[0].id] = [{"t": "WAIT", "sec": 5.0}]
	f.speichern_knopf.pressed.emit()
	_check(p._saved_for_target()[0].plans[G.team[0].id].is_empty(), "Der erste Druck überschreibt nichts")
	f.speichern_knopf.pressed.emit()
	_check(p._saved_for_target()[0].plans[G.team[0].id].size() == 1, "Der zweite Druck ersetzt den Stand")
	p.plans[G.team[0].id] = []
	f.liste.item_activated.emit(0)
	_check(p.plans[G.team[0].id].size() == 1, "Doppelklick in der Liste lädt die Planung")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
