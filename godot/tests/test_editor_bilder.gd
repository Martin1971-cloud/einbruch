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
	for kind in ["treppe_start", "treppe_ende"]:
		var bild: String = editor._bild_fuer(Vector2i.ZERO, kind, "")
		_pruefe("%s hat ein Bild" % kind, bild != "" and ResourceLoader.exists(bild))
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
