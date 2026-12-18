extends SceneTree
## Die Werkzeuge des Editors: Wand, Boden, Tür und Fenster ändern das Feld und die Türliste richtig.
## Es wird nichts gespeichert. Aufruf: godot --headless --path . --script res://tests/test_editor_werkzeuge.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._daten = GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	_pruefe("Wand auf leerem Boden", editor._neues_zeichen(".", "wand") == "W")
	_pruefe("Wand auf Außenfeld", editor._neues_zeichen("o", "wand") == "W")
	_pruefe("Wand überschreibt kein Möbel", editor._neues_zeichen("R", "wand") == "R")
	_pruefe("Boden entfernt Wand", editor._neues_zeichen("W", "boden") == ".")
	_pruefe("Boden entfernt Tür", editor._neues_zeichen("D", "boden") == ".")
	_pruefe("Boden lässt Möbel stehen", editor._neues_zeichen("R", "boden") == "R")
	_pruefe("Tür macht Wand zur Tür", editor._neues_zeichen("W", "tuer") == "D")
	_pruefe("Tür auf Tür wird Wand", editor._neues_zeichen("D", "tuer") == "W")
	_pruefe("Fenster macht Wand zum Fenster", editor._neues_zeichen("W", "fenster") == "F")
	_pruefe("Fenster auf Fenster wird Wand", editor._neues_zeichen("F", "fenster") == "W")
	_pruefe("Tür auf Boden bleibt Boden", editor._neues_zeichen(".", "tuer") == ".")

	var liste: Array = editor._daten.doors
	var anzahl := liste.size()
	editor._tuer_liste_anpassen(editor._daten, Vector2i(20, 5), "W", "D")
	_pruefe("Tür legt Eintrag an", liste.size() == anzahl + 1 and liste[-1].pos == [20, 5])
	editor._tuer_liste_anpassen(editor._daten, Vector2i(20, 5), "D", "W")
	_pruefe("Tür ohne Wand entfernt Eintrag", liste.size() == anzahl)
	editor._tuer_liste_anpassen(editor._daten, Vector2i(20, 5), "W", "F")
	_pruefe("Fenster legt Eintrag an", liste.size() == anzahl + 1 and liste[-1].kind == "glas")
	editor._tuer_liste_anpassen(editor._daten, Vector2i(20, 5), "F", "W")
	_pruefe("Fenster ohne Glas entfernt Eintrag", liste.size() == anzahl)

	editor._daten.map = ["WWW", "W.W"]
	editor._daten.floors = [{"id": "eg", "name": "EG", "rows": [0, 2]}]
	for i in range(editor._werkzeug.item_count):
		if editor._werkzeug.get_item_metadata(i) == "wand":
			editor._werkzeug.select(i)
	editor._klick(Vector2i(1, 1), true)
	_pruefe("Klick mit Wand-Werkzeug setzt Wand", editor._daten.map[1] == "WWW")

	editor._daten = GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	var breite_vorher := String(editor._daten.map[0]).length()
	editor._rand[0].value = 1
	editor._rand[1].value = 0
	editor._rand[2].value = 0
	editor._rand[3].value = 0
	editor._grundflaeche_anwenden()
	_pruefe("Grundfläche links +1 vergrößert die Karte", String(editor._daten.map[0]).length() == breite_vorher + 1)
	_pruefe("Grundfläche meldet die Änderung", editor._meldung.text == Texte.t("editor.grundflaeche_neu"))

	print("Ergebnis: %d Fehler" % _fails)
	editor.queue_free()
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
