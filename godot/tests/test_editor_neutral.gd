extends SceneTree
## Die Bedienung des Editors: nach einmaligem Setzen zurück zur Auswahl, Rechtsklick beendet jedes Werkzeug, Rahmen und
## Schild zeigen den Zustand, Ziehen verschiebt nur Angeklicktes, die Leertaste holt das letzte Werkzeug zurück.
## Es wird nichts gespeichert. Aufruf: godot --headless --path . --script res://tests/test_editor_neutral.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet")
	_pruefe_einmal(editor)
	_pruefe_zustand(editor)
	_pruefe_ziehen(editor)
	_pruefe_leertaste(editor)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_einmal(editor: Control) -> void:
	var pflanze: Button = editor._palette.kachel("moebel", "N")
	pflanze.button_pressed = true
	var feld := _freies_feld(editor)
	editor._klick(feld)
	_pruefe("Nach dem Möbel ist wieder die Auswahl aktiv", editor._pinsel.is_empty() and editor._werkzeuge.aktiv == "auswahl" and not pflanze.button_pressed)
	_pruefe("Das Gesetzte ist angewählt", editor._markiert == feld and feld in editor._ansicht.greifbar)
	editor._werkzeuge.waehle("tuer")
	var wand := _wand(editor)
	_strich(editor, wand)
	_pruefe("Auch die Tür wird einmal gesetzt", editor._zeichen_bei(wand) == "D" and editor._werkzeuge.aktiv == "auswahl")
	editor._werkzeuge.waehle("wand")
	_strich(editor, _freies_feld(editor))
	_pruefe("Die Wand bleibt zum Weiterziehen aktiv", editor._werkzeuge.aktiv == "wand")


func _pruefe_zustand(editor: Control) -> void:
	_pruefe("Mit Werkzeug ist der Rahmen farbig", editor._modus.scharf and editor._modus.schild.text.begins_with(Texte.t("editor.werkzeug_wand")))
	editor._rechtsklick(_freies_feld(editor))
	_pruefe("Rechtsklick beendet auch die oberen Werkzeuge", editor._werkzeuge.aktiv == "auswahl")
	_pruefe("In der Auswahl steht, dass ein Klick nichts ändert", not editor._modus.scharf and editor._modus.schild.text == Texte.t("editor.modus_neutral"))


func _pruefe_ziehen(editor: Control) -> void:
	var ansicht: GrundrissAnsicht = editor._ansicht
	var von := _freies_feld(editor)
	GebaeudeMoebel.setze(editor._daten, von, "N")
	editor._zeige_etage(editor._etage)
	var nach := _freies_feld(editor)
	editor._waehle(editor.OHNE_FELD)
	var vorher: Dictionary = editor._daten.duplicate(true)
	_ziehe(ansicht, von, nach)
	_pruefe("Ziehen ohne Anklicken verändert nichts", editor._daten == vorher)
	editor._klick(von)
	_ziehe(ansicht, von, nach)
	_pruefe("Das Angeklickte lässt sich ziehen", editor._zeichen_bei(nach) == "N" and editor._zeichen_bei(von) == ".")


func _pruefe_leertaste(editor: Control) -> void:
	editor._werkzeuge.waehle("boden")
	_leertaste(editor)
	_pruefe("Leertaste führt zur Auswahl", editor._werkzeuge.aktiv == "auswahl")
	_leertaste(editor)
	_pruefe("Noch einmal holt das letzte Werkzeug", editor._werkzeuge.aktiv == "boden")
	var pflanze: Button = editor._palette.kachel("moebel", "N")
	pflanze.button_pressed = true
	_leertaste(editor)
	_leertaste(editor)
	_pruefe("Auch eine Kachel kommt zurück", editor._pinsel.get("param", "") == "N" and pflanze.button_pressed)


func _leertaste(editor: Control) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.pressed = true
	editor._input(e)


func _strich(editor: Control, feld: Vector2i) -> void:
	editor._ansicht.strich_begonnen.emit()
	editor._ansicht.feld_gemalt.emit(feld)
	editor._ansicht.strich_beendet.emit()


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


func _punkt(ansicht: GrundrissAnsicht, feld: Vector2i) -> Vector2:
	return (Vector2(feld - Vector2i(0, ansicht.von)) + Vector2(0.5, 0.5)) * GrundrissAnsicht.FELD * ansicht.zoom


func _freies_feld(editor: Control) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		for x in String(editor._daten.map[y]).length():
			var f := Vector2i(x, y)
			if editor._zeichen_bei(f) == "." and GebaeudeBeute.eintrag_bei(editor._daten, f).is_empty() and not GebaeudeDeko.steht_dort(editor._daten, f):
				return f
	return Vector2i(-1, -1)


func _wand(editor: Control) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		var x := String(editor._daten.map[y]).find("W")
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
