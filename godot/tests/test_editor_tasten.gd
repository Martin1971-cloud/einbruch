extends SceneTree
## Tastenkürzel und Tooltips im Editor: Escape hebt die Auswahl auf, der Tooltip eines Feldes nennt, was dort liegt.
## Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_tasten.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._waehle(editor.OHNE_FELD)
	_pruefe("Ohne Feld ist die Aktionsauswahl gesperrt und zeigt die Überschrift", editor._aktion_wahl.disabled and editor._aktion_wahl.get_item_text(0) == Texte.t("editor.aktion_waehlen"))
	_taste(editor, KEY_3)
	_pruefe("Ziffern wählen kein Werkzeug mehr, das Feld bleibt ohne Auswahl", editor._markiert == editor.OHNE_FELD)
	editor._waehle(Vector2i(5, 3))
	_taste(editor, KEY_ESCAPE)
	_pruefe("Escape hebt die Feldauswahl auf", editor._markiert == editor.OHNE_FELD)

	editor._lade("kuriositaet2")
	var feld := 32.0
	_pruefe("Der Tooltip eines Feldes nennt die Bedeutung", editor._ansicht._get_tooltip(Vector2(5 * feld + 2, (2 - editor._ansicht.von) * feld + 2)).contains(Texte.t("code.h")))
	_pruefe("Außerhalb der Karte gibt es keinen Tooltip", editor._ansicht._get_tooltip(Vector2(-10, -10)) == "")
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _taste(editor: Control, code: Key) -> void:
	var ereignis := InputEventKey.new()
	ereignis.keycode = code
	ereignis.pressed = true
	editor._unhandled_key_input(ereignis)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
