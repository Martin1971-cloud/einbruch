extends SceneTree
## Die Ortsmarken der Stadtkarte sind größer klickbar, und auch der Name darunter wählt den Ort aus.
## Ein inaktiver Ort reagiert nicht. Aufruf: godot --headless --path . --script res://tests/test_stadtkarte_klick.gd
var _fails := 0
var _gewaehlt := ""


func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1


func _klick(m: CityMap, pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	m._gui_input(down)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	m._gui_input(up)


func _init() -> void:
	var m := CityMap.new()
	m.size = Vector2(600, 400)
	m.set_pins([
		{"id": "a", "name": "Alpha", "pos": Vector2(0.3, 0.3), "active": true},
		{"id": "b", "name": "Beta", "pos": Vector2(0.7, 0.7), "active": false},
	], "")
	m.picked.connect(func(id: String) -> void: _gewaehlt = id)
	var c: Vector2 = m._px(m.pins[0].pos)
	_gewaehlt = ""
	_klick(m, c + Vector2(18, 0))
	_check(_gewaehlt == "a", "Klick 18 px neben der Marke wählt den Ort (größere Trefferfläche)")
	_gewaehlt = ""
	_klick(m, c + Vector2(0, 18))
	_check(_gewaehlt == "a", "Klick auf den Namen unter der Marke wählt den Ort")
	_gewaehlt = ""
	_klick(m, c + Vector2(80, 0))
	_check(_gewaehlt == "", "Klick weit weg von Marke und Name wählt nichts")
	_gewaehlt = ""
	var cb: Vector2 = m._px(m.pins[1].pos)
	_klick(m, cb)
	_check(_gewaehlt == "", "Inaktiver Ort reagiert nicht auf Klick")
	_check(m._pin_at(c + Vector2(0, 18)) == "a", "Hover-Erkennung trifft den Namen ebenfalls")
	m.free()
	print("Ergebnis: %s" % ("alle Prüfungen bestanden" if _fails == 0 else "%d Fehler" % _fails))
	quit(_fails)
