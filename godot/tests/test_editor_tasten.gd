extends SceneTree
## Tastenkürzel und Tooltips im Editor: Ziffern 0 bis 8 wählen Werkzeuge,
## der Tooltip eines Feldes nennt, was dort liegt. Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_tasten.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	_pruefe("Ohne Wahl gilt die Auswahl, die Überschrift steht im Kopf", editor._werkzeug_wahl() == "auswahl" and editor._werkzeug.get_item_text(0) == Texte.t("editor.kopf_werkzeug"))
	_pruefe("Die Möbel-Auswahl steht beim Start auf der Überschrift, nicht auf R Regal", editor._moebel_code.selected == 0 and editor._moebel_code.is_item_disabled(0))
	_pruefe("Die Beute-Auswahl steht beim Start auf der Überschrift", editor._beute_wahl.selected == 0)
	_taste(editor, KEY_3)
	_pruefe("Taste 3 wählt das dritte Werkzeug (Tür)", editor._werkzeug_wahl() == "tuer")
	_taste(editor, KEY_0)
	_pruefe("Taste 0 wählt die Auswahl", editor._werkzeug_wahl() == "auswahl")
	_taste(editor, KEY_8)
	_pruefe("Taste 8 wählt den Fluchtwagen", editor._werkzeug_wahl() == "fluchtwagen")
	_taste(editor, KEY_3, true)
	_pruefe("Strg mit Ziffer ändert das Werkzeug nicht", editor._werkzeug_wahl() == "fluchtwagen")

	editor._lade("kuriositaet2")
	var feld := 32.0
	_pruefe("Der Tooltip eines Feldes nennt die Bedeutung", editor._ansicht._get_tooltip(Vector2(5 * feld + 2, (2 - editor._ansicht.von) * feld + 2)).contains(Texte.t("code.h")))
	_pruefe("Außerhalb der Karte gibt es keinen Tooltip", editor._ansicht._get_tooltip(Vector2(-10, -10)) == "")
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _taste(editor: Control, code: Key, mit_strg := false) -> void:
	var ereignis := InputEventKey.new()
	ereignis.keycode = code
	ereignis.pressed = true
	ereignis.ctrl_pressed = mit_strg
	editor._unhandled_key_input(ereignis)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
