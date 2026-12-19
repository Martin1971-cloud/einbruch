extends SceneTree
## Menü im Editor: Wand und Treppe zeigen ein Bild in der Vorschau, und jedes Bild ist eine vorhandene Datei.
## Aufruf: godot --headless --path . --script res://tests/test_editor_bilder.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	var wand: String = editor._bild_fuer(Vector2i.ZERO, "zeichen", "W")
	_pruefe("Die Wand hat ein Bild", wand != "" and ResourceLoader.exists(wand))
	_pruefe("Die erste Stufe zeigt die Treppe aufwärts", editor._bild_fuer(Vector2i.ZERO, "treppe_start", "") == GameData.TREPPE_AUFWAERTS)
	_pruefe("Das Treppenende zeigt die Treppe abwärts", editor._bild_fuer(Vector2i.ZERO, "treppe_ende", "") == GameData.TREPPE_ABWAERTS)
	for bild in [GameData.TREPPE_AUFWAERTS, GameData.TREPPE_ABWAERTS]:
		_pruefe("%s ist eine vorhandene Datei" % bild, ResourceLoader.exists(bild))
	var ohne_bild := []
	for id in GameData.ITEMS:
		if GameData.ITEMS[id].kat == "deko" or GameData.ITEMS[id].has("icon"):
			var bild: String = editor._bild_fuer(Vector2i.ZERO, "beute_setzen", id)
			if bild == "" or not ResourceLoader.exists(bild):
				ohne_bild.append(id)
	_pruefe("Jeder Beute- und Dekoeintrag hat ein Bild: %s" % str(ohne_bild), ohne_bild.is_empty())
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
