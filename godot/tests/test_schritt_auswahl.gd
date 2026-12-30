extends SceneTree
## Prüft die Markierung in der Schrittliste: sie steht an der Stelle der Zeitleiste, ein Klick springt dorthin, Esc löscht
## nichts, Wartezeit mitten im Plan, Löschen nur vom markierten Schritt bis zum Ende.
## Aufruf: godot --headless --path . --script res://tests/test_schritt_auswahl.gd

var _fehler := 0

func _check(ok: bool, was: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + was)
	if not ok:
		_fehler += 1

func _taste(p, code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	p._unhandled_input(e)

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
	p._setze_person(id)
	for sek in [5.0, 10.0, 15.0]:
		p._add(id, {"t": "WAIT", "sec": sek})
		p._on_changed()
	_check(p._sel.is_empty() and not p._detail_btn.is_visible_in_tree(), "Neue Schritte sind nicht ausgewählt")
	p._add(id, {"t": "CALL_CAR"})
	p._on_changed()
	await process_frame
	var stifte: Array = p._liste.eintraege.map(func(b) -> int: return b.get_child_count())
	_check(stifte == [1, 1, 1, 0], "Nur Warteschritte tragen den Stift (%s)" % str(stifte))
	p._undo()
	p._klick_schritt(id, 1)
	_check(p._detail_btn.text.contains("2") and p._liste.dauer.value == 10.0, "Ab dem zweiten Schritt fielen zwei weg, seine Dauer steht da")
	p._klick_schritt(id, 1)
	_check(p._sel.is_empty(), "Zweiter Klick hebt die Auswahl auf")
	p._klick_schritt(id, 1)
	_taste(p, KEY_ESCAPE)
	_check(p._sel.is_empty() and p.plans[id].size() == 3, "Esc hebt die Auswahl auf und löscht nichts")
	_taste(p, KEY_ESCAPE)
	_check(p.plans[id].size() == 3, "Auch ohne Auswahl löscht Esc nichts")
	p._klick_schritt(id, 1)
	p._liste.dauer.value = 30
	_check(p.plans[id][1].sec == 30.0 and p.plans[id].size() == 3 and int(p._sel.i) == 1, "Wartezeit mitten im Plan geändert")
	p._seek(2.0)
	_check(p._liste.markierte_zeile() == 0, "Der Pfeil folgt der Zeitleiste (%d)" % p._liste.markierte_zeile())
	p._seek(20.0)
	_check(p._liste.markierte_zeile() == 1 and p._liste.eintraege[1].button_pressed, "Später steht er beim zweiten Schritt")
	p._on_play()
	_check(not p._detail_btn.is_visible_in_tree(), "Beim Abspielen gibt es keine Knöpfe")
	p._on_play()
	_check(p._detail_btn.is_visible_in_tree(), "Angehalten sind sie wieder da")
	p._liste.eintraege[1].pressed.emit()
	_check(is_equal_approx(p._playhead, float(p._zeilen_je_person[id][1].von)), "Klick auf eine Zeile springt an ihren Anfang (%.1f)" % p._playhead)
	p._detail_btn.pressed.emit()
	_check(p.plans[id].size() == 1 and p._history.size() == 1 and p._sel.is_empty(), "Ab hier gelöscht: nur der erste bleibt")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
