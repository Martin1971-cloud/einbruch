extends SceneTree
## Vorschau am Mauszeiger und Statuszeile: Grün, wo der Klick geht, Rot mit Grund, wo nicht, ohne Farbe, wo nichts zu
## tun ist. Die Vorschau ändert nichts am Gebäude. Aufruf: godot --headless --path . --script res://tests/test_editor_vorschau.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet")
	var stand := JSON.stringify(editor._daten)
	var boden := _feld(editor, ".")
	var wand := _feld(editor, "W")
	var ansicht: GrundrissAnsicht = editor._ansicht

	ansicht.feld_ueberfahren.emit(boden, editor.OHNE_FELD)
	_pruefe("Mit „Auswahl“ gibt es keine Vorschau, unten steht, was der Klick tut", ansicht.vorschau.is_empty() and editor._status.text == Texte.t("editor.status_auswahl"))
	editor._palette.kachel("moebel", "M").button_pressed = true
	ansicht.feld_ueberfahren.emit(wand, editor.OHNE_FELD)
	_pruefe("Ein Möbel auf der Wand: rot mit Grund", ansicht.vorschau.farbe == EditorVorschau.ROT and editor._status.text.contains(Texte.t("moebel.nicht_frei")))
	ansicht.feld_ueberfahren.emit(boden, editor.OHNE_FELD)
	_pruefe("Die Vorschau zeigt Grundfläche und Bild des Möbels", ansicht.vorschau.groesse == GebaeudeMoebel.groesse_von("M", false))
	_pruefe("Die Statuszeile nennt das Ende mit Esc", editor._status.text.contains("Esc"))

	editor._palette.kachel("fluchtwagen", "").button_pressed = true
	ansicht.feld_ueberfahren.emit(_feld(editor, "o"), editor.OHNE_FELD)
	_pruefe("Wo es geht, ist die Vorschau nicht rot", ansicht.vorschau.farbe in [EditorVorschau.GRUEN, EditorVorschau.GELB] and ansicht.vorschau.bild != null)

	editor._werkzeuge.waehle("wand")
	ansicht.feld_ueberfahren.emit(wand, editor.OHNE_FELD)
	_pruefe("Werkzeug ohne Arbeit: keine Farbe, Grund unten", ansicht.vorschau.farbe == EditorVorschau.OHNE_FARBE and editor._status.text.contains(Texte.t("editor.status_nichts")))
	ansicht.feld_ueberfahren.emit(boden, editor.OHNE_FELD)
	_pruefe("Werkzeug auf freiem Boden: Vorschau mit Farbe", ansicht.vorschau.farbe.a > 0.0)
	_pruefe("Die Vorschau ändert das Gebäude nicht", JSON.stringify(editor._daten) == stand)

	editor._werkzeuge.waehle("auswahl")
	ansicht.feld_ueberfahren.emit(wand, boden)
	_pruefe("Ohne Stück auf dem Startfeld zeigt Ziehen keine Vorschau", ansicht.vorschau.is_empty())
	GebaeudeMoebel.setze(editor._daten, boden, "N")
	ansicht.feld_ueberfahren.emit(boden, editor.OHNE_FELD)
	_pruefe("Ein Möbel unter der Maus will erst angeklickt werden", editor._status.text == Texte.t("editor.status_auswahl_erst"))
	editor._klick(boden)
	ansicht.feld_ueberfahren.emit(boden, editor.OHNE_FELD)
	_pruefe("Angeklickt lässt es sich ziehen", editor._status.text == Texte.t("editor.status_auswahl_ziehen"))
	ansicht.feld_ueberfahren.emit(wand, boden)
	_pruefe("Ziehen auf die Wand: rot", ansicht.vorschau.farbe == EditorVorschau.ROT and ansicht.vorschau.feld == wand)
	var ziel := boden + Vector2i(1, 0)
	ansicht.feld_ueberfahren.emit(ziel, boden)
	_pruefe("Beim Ziehen steht das Bild am neuen Platz", ansicht.vorschau.feld == ziel and ansicht.vorschau.bild != null)
	ansicht.feld_ueberfahren.emit(editor.OHNE_FELD, editor.OHNE_FELD)
	_pruefe("Außerhalb verschwindet die Vorschau", ansicht.vorschau.is_empty() and editor._status.text == Texte.t("editor.status_ohne_feld"))
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _feld(editor: Control, zeichen: String) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		for x in String(editor._daten.map[y]).length():
			var f := Vector2i(x, y)
			if editor._zeichen_bei(f) == zeichen and GebaeudeBeute.eintrag_bei(editor._daten, f).is_empty() and GebaeudeDeko.eintrag_bei(editor._daten, f).is_empty():
				return f
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
