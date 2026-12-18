extends SceneTree
## Vorschau im Aktionsmenü: ein Möbel mit Bild zeigt sein Bild größer neben dem Menü, eine Gruppe nicht.
## Geprüft wird die Anzeige (nicht die Maus selbst); der Editor bleibt unverändert, nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_vorschau.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._daten = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	editor._verlauf.leeren()
	var frei := _erstes_freie_feld(editor._daten)
	editor._waehle(frei)

	var nr := -1
	for i in range(editor._aktion_liste.size()):
		if editor._aktion_liste[i].kind == "moebel" and editor._aktion_liste[i].param == "N":
			nr = i
	_pruefe("Die Pflanze steht in der Auswahl", nr >= 0)
	var menue: PopupMenu = _menue_mit(nr, editor._aktion_menue)
	_pruefe("Der Eintrag im Menü ist gefunden", menue != null)

	editor._zeige_vorschau(nr, menue)
	_pruefe("Die Vorschau erscheint bei einem Möbel mit Bild", editor._vorschau.visible)
	_pruefe("Die Vorschau zeigt das Bild", editor._vorschau_bild.texture != null)
	_pruefe("Die Vorschau nennt den Namen", editor._vorschau_name.text == editor._aktion_liste[nr].name)

	editor._zeige_vorschau(-1, menue)
	_pruefe("Ohne Eintrag verschwindet die Vorschau", not editor._vorschau.visible)

	var gruppe := -1
	for i in range(editor._aktion_menue.item_count):
		if editor._aktion_menue.get_item_submenu_node(i) != null:
			gruppe = editor._aktion_menue.get_item_id(i)
			break
	editor._zeige_vorschau(gruppe, editor._aktion_menue)
	_pruefe("Für eine Gruppe gibt es keine Vorschau", not editor._vorschau.visible)

	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Das Untermenü, in dem der Eintrag mit dieser Id steht (Gruppen werden durchsucht).
func _menue_mit(id: int, menue: PopupMenu) -> PopupMenu:
	if menue.get_item_index(id) >= 0:
		return menue
	for i in range(menue.item_count):
		var untermenue: PopupMenu = menue.get_item_submenu_node(i)
		if untermenue != null:
			var gefunden := _menue_mit(id, untermenue)
			if gefunden != null:
				return gefunden
	return null


func _erstes_freie_feld(daten: Dictionary) -> Vector2i:
	for y in range(daten.map.size()):
		for x in range(daten.map[y].length()):
			if daten.map[y][x] == ".":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
