extends SceneTree
## Ungespeicherte Änderungen im Editor: Stern am Gebäude, Nachfrage vor dem Verwerfen, Tasten Strg+S und Entf.
## Aufruf: godot --headless --path . --script res://tests/test_editor_sicherung.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kiosk")
	var s: EditorSicherung = editor._sicherung
	_pruefe("Frisch geladen ist nichts geändert", not s.geaendert(editor._daten) and _name(editor) == Texte.t("ziel.kiosk.name"))
	var feld := _freies_feld(editor)
	editor._waehle(feld)
	editor._fuehre_aus(feld, editor._aktion(feld, "zeichen", "W", "Wand"))
	_pruefe("Nach einer Änderung steht ein Stern am Gebäude", _name(editor) == Texte.t("ziel.kiosk.name") + " *")
	editor._rueckgaengig()
	_pruefe("Rückgängig bis zum gespeicherten Stand nimmt den Stern weg", _name(editor) == Texte.t("ziel.kiosk.name"))
	editor._wiederholen()

	var index: int = editor._auswahl.selected
	editor._auswahl.item_selected.emit(index + 1)
	_pruefe("Gebäudewechsel fragt erst nach", s.visible and editor._zid == "kiosk")
	s.hide()
	s.canceled.emit()
	_pruefe("Abbrechen behält Gebäude und Änderung", editor._zid == "kiosk" and editor._zeichen_bei(feld) == "W")

	editor._waehle(feld)
	_taste(editor, KEY_DELETE)
	_pruefe("Entf entfernt das Bauteil", editor._zeichen_bei(feld) == ".")

	editor._waehle(feld)
	editor._fuehre_aus(feld, editor._aktion(feld, "zeichen", "W", "Wand"))
	editor._auswahl.item_selected.emit(index + 1)
	s.custom_action.emit(&"verwerfen")
	_pruefe("Verwerfen lädt das andere Gebäude ohne Stern", editor._zid != "kiosk" and not s.geaendert(editor._daten))
	editor._lade("kiosk")
	_pruefe("Die verworfene Änderung ist nicht in der Datei", editor._zeichen_bei(feld) == ".")

	var ordner := GebaeudeDatei.ordner()
	var kopie := ordner.path_join("kiosk.json")
	var alt := FileAccess.get_file_as_string(kopie) if FileAccess.file_exists(kopie) else ""
	editor._waehle(feld)
	editor._fuehre_aus(feld, editor._aktion(feld, "zeichen", "W", "Wand"))
	_taste(editor, KEY_S, true)
	_pruefe("Strg+S speichert und nimmt den Stern weg", _name(editor) == Texte.t("ziel.kiosk.name") and FileAccess.file_exists(kopie))
	editor._waehle(feld)
	_taste(editor, KEY_DELETE)
	editor.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_pruefe("Schließen des Fensters fragt nach", s.visible)
	s.hide()
	editor._auswahl.item_selected.emit(index + 1)
	s.hide()
	s.confirmed.emit()
	_pruefe("„Speichern“ im Dialog speichert und wechselt dann", editor._zid != "kiosk")
	editor._lade("kiosk")
	_pruefe("Der gespeicherte Stand ist in der Datei", editor._zeichen_bei(feld) == ".")
	if alt == "":
		DirAccess.remove_absolute(kopie)
	else:
		FileAccess.open(kopie, FileAccess.WRITE).store_string(alt)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _name(editor: Control) -> String:
	return editor._auswahl.get_item_text(editor._auswahl.selected)


func _freies_feld(editor: Control) -> Vector2i:
	var karte: Array = editor._daten.map
	for y in karte.size():
		for x in range(1, String(karte[y]).length() - 1):
			if String(karte[y]).substr(x - 1, 3) == "...":
				return Vector2i(x, y)
	return Vector2i.ZERO


func _taste(editor: Control, code: int, strg := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.ctrl_pressed = strg
	e.pressed = true
	editor._unhandled_key_input(e)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
