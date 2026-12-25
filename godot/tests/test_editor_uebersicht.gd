extends SceneTree
## Übersicht im Editor: Bilder statt Buchstaben, Gebäudenamen, einklappbare Flächenauswahl, deckendes Menü.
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
	var kopf: Button = editor._flaechen_kopf
	var rahmen: Control = kopf.get_parent().get_parent()
	kopf.pressed.emit()
	_pruefe("Zugeklappt gibt die Flächenauswahl ihre Breite frei", rahmen.custom_minimum_size.x == 0.0 and kopf.text == "")
	kopf.pressed.emit()
	_pruefe("Aufgeklappt ist sie wieder da", rahmen.custom_minimum_size.x > 0.0)
	var grund: StyleBoxFlat = editor._aktion_menue.get_theme_stylebox("panel")
	_pruefe("Das Aktionsmenü ist deckend", grund.bg_color.a == 1.0)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
