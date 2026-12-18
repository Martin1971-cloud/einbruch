extends SceneTree
## Vorschau im Aktionsmenü: fährt die Maus auf eine Aktion, zeigt das Bild groß neben der Liste, mit Namen.
## Geprüft wird das Signal der Schaltfläche (nicht die echte Maus); der Editor bleibt unverändert, nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_vorschau.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._daten = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	editor._verlauf.leeren()
	editor._waehle(_erstes_freie_feld(editor._daten))

	var a := {}
	for k in editor._aktion_liste:
		if k.kind == "moebel" and k.param == "N":
			a = k
	_pruefe("Die Pflanze steht in der Auswahl", not a.is_empty())
	var knopf := _knopf(editor._menue_liste, a.name)
	_pruefe("Die Pflanze hat eine Schaltfläche in der Liste", knopf != null)

	knopf.mouse_entered.emit()
	_pruefe("Fährt die Maus auf die Aktion, erscheint das Bild", editor._vorschau_bild.texture != null)
	_pruefe("Die Vorschau nennt den Namen", editor._vorschau_name.text == a.name)

	knopf.mouse_exited.emit()
	_pruefe("Verlässt die Maus die Aktion, ist die Vorschau leer", editor._vorschau_bild.texture == null and editor._vorschau_name.text == "")

	editor._zeige_vorschau({"bild": "res://gibt_es_nicht.png", "name": "Ohne Bild"})
	_pruefe("Fehlt das Bild, bleibt nur der Name", editor._vorschau_bild.texture == null and editor._vorschau_name.text == "Ohne Bild")

	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _erstes_freie_feld(daten: Dictionary) -> Vector2i:
	for y in range(daten.map.size()):
		for x in range(daten.map[y].length()):
			if daten.map[y][x] == ".":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _knopf(wurzel: Node, text: String) -> Button:
	if wurzel is Button and wurzel.text == text:
		return wurzel
	for kind in wurzel.get_children():
		var gefunden := _knopf(kind, text)
		if gefunden != null:
			return gefunden
	return null


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
