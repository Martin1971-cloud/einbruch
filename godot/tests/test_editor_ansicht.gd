extends SceneTree
## Editor-Ansicht beim Gebäudewechsel: Ein Gebäude ohne Stockwerke (kiosk) zeigt seine ganze Karte,
## ein Gebäude mit Stockwerken zeigt das EG, und ein fehlendes OG leert die Ansicht. Nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_ansicht.gd
var _fails := 0


func _init() -> void:
	await _pruefe_ablauf()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_ablauf() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame

	editor._lade("kiosk")
	var kiosk: Array = GebaeudeDatei.lade("res://gebaeude/kiosk.json").map
	_pruefe("Kiosk ohne Stockwerke: die ganze Karte wird gezeigt", editor._ansicht.zeilen == kiosk)
	_pruefe("Kiosk: Ansicht umfasst alle Zeilen", editor._ansicht.bis == kiosk.size() and editor._ansicht.von == 0)

	editor._lade("kuriositaet")
	var kur: Dictionary = GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")
	var eg: Array = kur.floors[0].rows
	_pruefe("Gebäude mit Stockwerken: das EG wird gezeigt", editor._ansicht.von == int(eg[0]) and editor._ansicht.bis == int(eg[1]))

	editor._lade("kiosk")
	_pruefe("Zurück auf Kiosk: kein Rest des vorherigen Gebäudes", editor._ansicht.zeilen == kiosk)

	editor._zeige_etage(1)
	_pruefe("Kiosk ohne OG: die Ansicht ist leer", editor._ansicht.zeilen.is_empty())

	editor.queue_free()


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
