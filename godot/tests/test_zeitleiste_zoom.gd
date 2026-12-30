extends SceneTree
## Prüft die Zeitleiste vergrößert: Mausrad um den Zeiger, Verschieben, Klick trifft die richtige Zeit, „Alles“,
## und der Ausschnitt wandert mit der Abspielmarke.
## Aufruf: godot --headless --path . --script res://tests/test_zeitleiste_zoom.gd

var _fehler := 0

func _check(ok: bool, was: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + was)
	if not ok:
		_fehler += 1

func _rad(g, taste: MouseButton, x: float, umschalt := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = taste
	e.pressed = true
	e.shift_pressed = umschalt
	e.position = Vector2(x, 40)
	g._gui_input(e)

func _init() -> void:
	await process_frame
	var g = load("res://scripts/ui/gantt.gd").new()
	root.add_child(g)
	g.size = Vector2(1400, 120)
	g.set_data({"a": [{"i": 0, "t": "WAIT", "start": 0.0, "end": 200.0}]}, {}, [{"id": "a", "name": "A", "color": Color.WHITE}], 200.0, -1.0)
	var x: float = g._x(100.0)
	_rad(g, MOUSE_BUTTON_WHEEL_UP, x)
	_rad(g, MOUSE_BUTTON_WHEEL_UP, x)
	_check(g.zoom > 1.5 and g.rollbalken.visible, "Mausrad vergrößert, der Rollbalken erscheint")
	_check(is_equal_approx(g._x(100.0), x), "Der Zeitpunkt unter dem Zeiger bleibt stehen")
	var gesucht: Array = []
	g.seek.connect(func(t: float) -> void: gesucht.append(t))
	_check(is_equal_approx(g._zeit_bei(g._x(90.0)), 90.0), "Ein Punkt der Leiste ergibt dieselbe Zeit zurück")
	var davor: float = g.ab
	_rad(g, MOUSE_BUTTON_WHEEL_DOWN, x, true)
	_check(g.ab > davor, "Umschalt und Mausrad verschieben")
	g.set_playhead(5.0)
	_check(g._sichtbar(5.0, 5.0), "Der Ausschnitt folgt der Abspielmarke zurück")
	g.set_playhead(190.0)
	_check(g._sichtbar(190.0, 190.0), "Und nach vorn")
	for n in 40:
		_rad(g, MOUSE_BUTTON_WHEEL_UP, x)
	_check(is_equal_approx(g._spanne(), g.MIN_SPANNE_S), "Kleiner als %d Sekunden wird der Ausschnitt nicht" % int(g.MIN_SPANNE_S))
	g.alles_knopf.pressed.emit()
	_check(g.zoom == 1.0 and g.ab == 0.0 and not g.rollbalken.visible, "„Alles“ zeigt den ganzen Plan")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
