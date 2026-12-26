extends SceneTree
## Bedienung des Editors: Ein Klick wählt ein Feld aus. Nur nicht Mögliches (etwa ein belegtes Feld) wird abgewiesen;
## Regelverletzungen erscheinen als Hinweis und die Aktion läuft trotzdem, Rückgängig stellt sie zurück.
## Nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_aktionen.gd
var _fails := 0


func _init() -> void:
	await _pruefe_ablauf()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Die Aktion einer Kachel der Leiste mit ihrer Prüfung auf diesem Feld.
func _aktion(editor: Control, feld: Vector2i, art: String, param: String) -> Dictionary:
	var a: Dictionary = editor._palette.kachel(art, param, "holz" if param == "D" else "").get_meta("eintrag").duplicate()
	a.merge(editor._pruefe_aktion(feld, a))
	return a


func _pruefe_ablauf() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet")
	var vorher := String(editor._daten.map[1])

	editor._waehle(Vector2i(13, 1))
	_pruefe("Ein Klick wählt das Feld aus", editor._markiert == Vector2i(13, 1))
	_pruefe("Die Infozeile nennt Koordinaten und Art", editor._eigenschaften.info.text.contains("13, 1") and editor._eigenschaften.info.text.contains(Texte.t("editor.feld_wand")))
	_pruefe("Auswählen ändert das Feld nicht", String(editor._daten.map[1]) == vorher)

	var tuer := _aktion(editor, Vector2i(13, 1), "zeichen", "D")
	_pruefe("Wand an der Außenfläche: Tür setzen ist möglich", not tuer.is_empty() and not tuer.sperre)
	var ecke := _aktion(editor, Vector2i(2, 1), "zeichen", "D")
	_pruefe("Gebäudeecke: Tür setzen ist möglich, die Regel steht als Hinweis dabei", not ecke.is_empty() and not ecke.sperre)
	_pruefe("Der Hinweis nennt die Regel A01", ecke.hinweis.contains("A01"))

	editor._fuehre_aus(Vector2i(2, 1), ecke)
	_pruefe("Eine Regelverletzung hindert die Aktion nicht", editor._daten.map[1][2] == "D")
	editor._rueckgaengig()
	_pruefe("Rückgängig stellt die Wand an der Ecke wieder her", String(editor._daten.map[1]) == vorher)

	editor._fuehre_aus(Vector2i(13, 1), tuer)
	_pruefe("Eine erlaubte Aktion setzt die Tür", editor._daten.map[1][13] == "D")
	_pruefe("Die Tür steht in der Türliste", editor._daten.doors.any(func(t): return t.pos[0] == 13 and t.pos[1] == 1))
	editor._rueckgaengig()
	_pruefe("Rückgängig stellt die Wand wieder her", String(editor._daten.map[1]) == vorher)

	var moebel: Dictionary = editor._palette.kachel("moebel", "R").get_meta("eintrag")
	_pruefe("Auf freien Boden geht ein Möbel", EditorPalette.sperrgrund(moebel, ".", false) == "")
	_pruefe("In eine Wand geht kein Möbel", EditorPalette.sperrgrund(moebel, "W", false) == "moebel.nicht_frei")

	editor._waehle(editor.OHNE_FELD)
	_pruefe("Escape-Auswahl: kein Feld markiert", editor._markiert == editor.OHNE_FELD)

	editor.queue_free()


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
