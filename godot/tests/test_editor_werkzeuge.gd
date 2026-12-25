extends SceneTree
## Werkzeuge des Editors: Malen mit gedrückter Taste als ein Schritt, Löschen, Zoom mit dem Mausrad und ein
## Aktionsmenü, das offen bleibt und zuletzt Benutztes zeigt.
## Aufruf: godot --headless --path . --script res://tests/test_editor_werkzeuge.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kiosk")
	var reihe := _freie_reihe(editor)
	var ansicht: GrundrissAnsicht = editor._ansicht

	editor._werkzeuge.waehle("wand")
	_pruefe("Das Werkzeug „Wand“ schaltet auf Malen", ansicht.malen)
	_ziehe(ansicht, reihe, reihe + Vector2i(2, 0))
	_pruefe("Ein Zug setzt alle Felder dazwischen", _zeichen(editor, reihe, 3) == "WWW")
	editor._rueckgaengig()
	_pruefe("Ein Strich ist ein Schritt im Verlauf", _zeichen(editor, reihe, 3) == "...")
	editor._wiederholen()
	editor._werkzeuge.waehle("tuer")
	_ziehe(ansicht, reihe + Vector2i(1, 0), reihe + Vector2i(1, 0))
	_pruefe("Das Werkzeug „Tür“ setzt eine Tür in die Wand", _zeichen(editor, reihe, 3) == "WDW")
	editor._werkzeuge.waehle("loeschen")
	_ziehe(ansicht, reihe, reihe + Vector2i(2, 0))
	_pruefe("Das Werkzeug „Löschen“ räumt Wand und Tür weg", _zeichen(editor, reihe, 3) == "...")
	editor._werkzeuge.waehle("auswahl")
	_pruefe("„Auswahl“ malt nicht", not ansicht.malen)

	var breite := ansicht.custom_minimum_size.x
	_rad(ansicht, MOUSE_BUTTON_WHEEL_UP)
	_pruefe("Das Mausrad vergrößert", ansicht.custom_minimum_size.x > breite)
	var mitte := (Vector2(reihe - Vector2i(0, ansicht.von)) + Vector2(0.5, 0.5)) * GrundrissAnsicht.FELD * ansicht.zoom
	_pruefe("Vergrößert trifft die Maus weiter das richtige Feld", ansicht._feld_bei(mitte) == reihe)
	for i in 40:
		_rad(ansicht, MOUSE_BUTTON_WHEEL_DOWN)
	_pruefe("Der Zoom hat eine Untergrenze", is_equal_approx(ansicht.zoom, GrundrissAnsicht.ZOOM_MIN))

	editor._waehle(reihe)
	var gruppe: Button = _knopf(editor._menue_liste, Texte.t("editor.gruppe_bauteile"))
	gruppe.button_pressed = true
	_pruefe("Vor der ersten Aktion gibt es kein „Zuletzt benutzt“", _knopf(editor._menue_liste, Texte.t("editor.gruppe_zuletzt")) == null)
	editor._aktion_gewaehlt(_nummer(editor, "W"))
	editor._waehle(reihe + Vector2i(1, 0))
	gruppe = _knopf(editor._menue_liste, Texte.t("editor.gruppe_bauteile"))
	_pruefe("Eine geöffnete Gruppe bleibt beim nächsten Feld offen", gruppe.button_pressed)
	var zuletzt: Button = _knopf(editor._menue_liste, Texte.t("editor.gruppe_zuletzt"))
	_pruefe("Die benutzte Aktion steht offen unter „Zuletzt benutzt“", zuletzt != null and zuletzt.button_pressed)

	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _nummer(editor: Control, zeichen: String) -> int:
	for i in editor._aktion_liste.size():
		if editor._aktion_liste[i].kind == "zeichen" and editor._aktion_liste[i].param == zeichen:
			return i
	return -1


func _knopf(box: Node, text: String) -> Button:
	for b in box.find_children("*", "Button", true, false):
		if b.text == text and not b.is_queued_for_deletion():
			return b
	return null


func _zeichen(editor: Control, ab: Vector2i, anzahl: int) -> String:
	var s := ""
	for i in anzahl:
		s += editor._zeichen_bei(ab + Vector2i(i, 0))
	return s


## Fünf freie Felder nebeneinander, die mittleren drei werden bemalt.
func _freie_reihe(editor: Control) -> Vector2i:
	var karte: Array = editor._daten.map
	for y in karte.size():
		var x := String(karte[y]).find(".....")
		if x >= 0:
			return Vector2i(x + 1, y)
	return Vector2i.ZERO


func _punkt(ansicht: GrundrissAnsicht, feld: Vector2i) -> Vector2:
	return (Vector2(feld - Vector2i(0, ansicht.von)) + Vector2(0.5, 0.5)) * GrundrissAnsicht.FELD * ansicht.zoom


## Linke Taste drücken, in einer Bewegung zum Ziel, loslassen.
func _ziehe(ansicht: GrundrissAnsicht, von: Vector2i, nach: Vector2i) -> void:
	var druck := InputEventMouseButton.new()
	druck.button_index = MOUSE_BUTTON_LEFT
	druck.pressed = true
	druck.position = _punkt(ansicht, von)
	ansicht._gui_input(druck)
	var zug := InputEventMouseMotion.new()
	zug.position = _punkt(ansicht, nach)
	zug.button_mask = MOUSE_BUTTON_MASK_LEFT
	ansicht._gui_input(zug)
	var los := InputEventMouseButton.new()
	los.button_index = MOUSE_BUTTON_LEFT
	los.position = _punkt(ansicht, nach)
	ansicht._gui_input(los)


func _rad(ansicht: GrundrissAnsicht, taste: int) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = taste
	e.pressed = true
	ansicht._gui_input(e)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
