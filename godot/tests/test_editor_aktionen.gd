extends SceneTree
## Bedienung des Editors: Ein Klick wählt ein Feld aus, das Menü zeigt nur die Aktionen für dieses Feld,
## nur nicht mögliche Aktionen (etwa ein belegtes Feld) sind gesperrt; Regelverletzungen erscheinen als Hinweis und
## die Aktion läuft trotzdem. Die Vorschau zeigt beim Malen Rot, Gelb oder Grün, und Rückgängig stellt die Änderung wieder her.
## Nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_aktionen.gd
var _fails := 0


func _init() -> void:
	await _pruefe_ablauf()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _werkzeug(editor: Control, werk: String) -> void:
	for i in range(editor._werkzeug.item_count):
		if editor._werkzeug.get_item_metadata(i) == werk:
			editor._werkzeug.select(i)


## Die Aktion mit dieser Art und diesem Parameter auf dem Feld, oder ein leeres Wörterbuch.
func _aktion(editor: Control, feld: Vector2i, art: String, param: String) -> Dictionary:
	for a in editor._aktionen(feld):
		if a.kind == art and a.param == param:
			return a
	return {}


func _pruefe_ablauf() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet")
	var vorher := String(editor._daten.map[1])

	editor._klick(Vector2i(13, 1), true)
	_pruefe("Ein Klick wählt das Feld aus", editor._markiert == Vector2i(13, 1))
	_pruefe("Die Infozeile nennt Koordinaten und Art", editor._info.text.contains("13, 1") and editor._info.text.contains(Texte.t("editor.feld_wand")))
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

	_werkzeug(editor, "tuer")
	editor._vorschau_bei(Vector2i(2, 1))
	_pruefe("Vorschau in der Ecke ist gelb (Hinweis)", editor._ansicht.vorschau_farbe == editor.FARBE_HINWEIS)
	editor._vorschau_bei(Vector2i(13, 1))
	_pruefe("Vorschau an der Wand ist nicht rot", editor._ansicht.vorschau_farbe != editor.FARBE_SPERRE)
	_werkzeug(editor, "auswahl")
	editor._vorschau_bei(Vector2i(13, 1))
	_pruefe("Ohne Malwerkzeug gibt es keine Vorschau", editor._ansicht.vorschau == editor.OHNE_FELD)

	editor._waehle_eintrag(editor._moebel_code, "R")
	_pruefe("Auf freiem Boden ist Möbel setzen mit der Möbelart aus dem Kopf angeboten", not _aktion(editor, Vector2i(5, 3), "moebel", "R").is_empty())
	_pruefe("Auf einer Wand ist kein Möbel angeboten", _aktion(editor, Vector2i(13, 1), "moebel", "R").is_empty())

	editor._waehle(editor.OHNE_FELD)
	_pruefe("Escape-Auswahl: kein Feld markiert", editor._markiert == editor.OHNE_FELD)

	editor.queue_free()


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
