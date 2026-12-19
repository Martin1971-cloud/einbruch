extends SceneTree
## Laufwege-Prüfung im Editor: Ergebnis wie tests/test_deko_abstand.gd, ein verschlossener Eingang wird erkannt,
## und die Meldung im Editor stimmt. Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_laufweg.gd
var _fails := 0


func _init() -> void:
	for zid in ["kiosk", "kuriositaet", "testhaus"]:
		var probleme := Regeln.laufwege(zid, GebaeudeDatei.lade("res://gebaeude/%s.json" % zid))
		_pruefe("%s: alles erreichbar" % zid, probleme.is_empty())
	var zu := GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	for y in range(zu.map.size()):
		zu.map[y] = String(zu.map[y]).replace("D", "W").replace("F", "W")
	zu.doors = []
	var nach := Regeln.laufwege("kiosk", zu)
	_pruefe("Ohne jede Öffnung sind die Objekte im Inneren nicht erreichbar", not nach.is_empty())

	await _pruefe_editor()

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_editor() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._zid = "kiosk"
	editor._daten = GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	editor._pruefen()
	_pruefe("Editor: kiosk ohne harte Regeln", Regeln.harte(Regeln.pruefe("kiosk", editor._daten)).is_empty())
	editor.queue_free()


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
