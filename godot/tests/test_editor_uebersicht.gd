extends SceneTree
## Übersicht im Editor: Bilder statt Buchstaben, Gebäudenamen, gelber Rand und lesbare Namen auf den Kacheln.
## Aufruf: godot --headless --path . --script res://tests/test_editor_uebersicht.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	var ohne := {}
	for zid in ["kiosk", "kuriositaet", "kuriositaet2", "testhaus"]:
		editor._lade(zid)
		var mit: Dictionary = editor._ansicht._felder_mit_bild()
		var karte: Array = editor._daten.map
		for y in karte.size():
			for x in String(karte[y]).length():
				var z: String = String(karte[y])[x]
				if not GrundrissAnsicht.FARBEN.has(z) and not mit.has(Vector2i(x, y)):
					ohne[z] = zid
	_pruefe("Jedes Möbel und jede Bedienstelle hat ein Bild: %s" % [ohne], ohne.is_empty())
	_pruefe("Die Auswahl zeigt den Namen des Gebäudes", editor._auswahl.get_item_text(editor._auswahl.selected) == Texte.t("ziel.testhaus.name"))
	var sessel := EditorBilder.bild("V")
	_pruefe("Ein Bild mit breitem Rand wird zugeschnitten: %s" % sessel.get_size(), sessel.get_width() < 200 and sessel.get_height() < 250)
	var gewaehlt: Button = (editor._flaechen.values()[0] as ButtonGroup).get_pressed_button()
	var rand := gewaehlt.get_theme_stylebox("pressed") as StyleBoxFlat
	_pruefe("Die gewählte Kachel hat einen gelben Rand", rand != null and rand.border_width_left >= 3 and rand.border_color.g > 0.7 and rand.border_color.b < 0.4)
	var zu_breit := []
	for k: Button in editor._palette.find_children("*", "Button", true, false):
		if k.toggle_mode:
			var name: Label = k.find_child("Name", true, false)
			if EditorPalette.laengstes_wort(name.text, name.get_theme_font_size("font_size")) > k.custom_minimum_size.x - 12.0:
				zu_breit.append(name.text)
	_pruefe("Kein Name auf den Kacheln ist abgeschnitten: %s" % str(zu_breit), zu_breit.is_empty())
	var frei := Vector2i(-1, -1)
	for y in editor._daten.map.size():
		for x in String(editor._daten.map[y]).length():
			if frei.x < 0 and String(editor._daten.map[y])[x] == "." and GebaeudeBeute.wand_blick(editor._daten, Vector2i(x, y)) != "" and GebaeudeBeute.eintrag_bei(editor._daten, Vector2i(x, y)).is_empty():
				frei = Vector2i(x, y)
	editor._daten.loot = editor._daten.loot.filter(func(l): return l.id != "portraet")
	GebaeudeBeute.setze(editor._daten, frei, ".", "portraet", 2000)
	editor._zeige_etage(editor._etage)
	_pruefe("Ein Gemälde hat im Grundriss ein Bild an seiner Wand", editor._ansicht.bilder.any(func(b): return b.feld == frei and b.get("wand", "") != ""))
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
