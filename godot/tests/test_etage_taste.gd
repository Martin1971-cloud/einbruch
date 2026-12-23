extends SceneTree
## Etagen im Grundriss: Bild hoch und Bild runter wechseln die Etage, und jede Person zeigt ihr Etagen-Kürzel.
## Aufruf: godot --headless --path godot --script res://tests/test_etage_taste.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _taste(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	return ev


var _frames := 0


func _process(_d: float) -> bool:
	_frames += 1
	if _frames < 2:
		return false
	var g := GridView.new()
	g.target = GameData.TARGETS["kuriositaet"]
	root.add_child(g)
	_check(g._etage_der_zeile(5.0) == 0, "Zeile 5 liegt im EG")
	_check(g._etage_der_zeile(15.0) == 1, "Zeile 15 liegt im OG")
	_check(g._etage_der_zeile(-1.0) == -1, "Keine Zeile: keine Etage")
	g.view_floor = -1
	g._unhandled_key_input(_taste(KEY_PAGEDOWN))
	_check(g.view_floor == 1, "Bild runter wechselt ins OG")
	g._unhandled_key_input(_taste(KEY_PAGEDOWN))
	_check(g.view_floor == 1, "Bild runter im OG bleibt im OG")
	g._unhandled_key_input(_taste(KEY_PAGEUP))
	_check(g.view_floor == 0, "Bild hoch wechselt ins EG")
	g._unhandled_key_input(_taste(KEY_PAGEUP))
	_check(g.view_floor == 0, "Bild hoch im EG bleibt im EG")
	g.alle_etagen = true
	g._unhandled_key_input(_taste(KEY_PAGEDOWN))
	_check(not g.alle_etagen and g.view_floor == 1, "Eine Taste beendet den Alle-Etagen-Modus")
	g.target = GameData.TARGETS["kiosk"]
	g.view_floor = -1
	g._unhandled_key_input(_taste(KEY_PAGEDOWN))
	_check(g.view_floor == -1, "Kiosk ohne Etagen: die Taste tut nichts")
	print("Fehler: %d" % _fails)
	g.free()
	quit(1 if _fails > 0 else 0)
	return false
