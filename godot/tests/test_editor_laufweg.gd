extends SceneTree
## Laufwege-Prüfung im Editor: Ergebnis wie tests/test_deko_abstand.gd, ein verschlossener Eingang wird erkannt,
## und die Meldung im Editor stimmt. Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_laufweg.gd
var _fails := 0


func _init() -> void:
	for zid in ["kiosk", "kuriositaet", "testhaus"]:
		var probleme := GebaeudePruefung.laufwege(zid, GebaeudeDatei.lade("res://gebaeude/%s.json" % zid))
		_pruefe("%s: alles erreichbar" % zid, probleme.is_empty())

	var k2 := GebaeudeDatei.lade("res://gebaeude/kuriositaet2.json")
	var ids := []
	for p in GebaeudePruefung.laufwege("kuriositaet2", k2):
		ids.append(p[1])
	_pruefe("kuriositaet2: alles erreichbar, das OG über die Treppe", ids.is_empty())
	var ohne_treppe := GebaeudeDatei.lade("res://gebaeude/kuriositaet2.json")
	ohne_treppe.treppen = []
	var offen := []
	for p in GebaeudePruefung.laufwege("kuriositaet2", ohne_treppe):
		offen.append(p[1])
	_pruefe("kuriositaet2 ohne Treppe: die vier OG-Objekte sind nicht erreichbar", offen == ["deko_regal_2", "deko_schreibtisch_1", "deko_vitrine_3", "deko_safe_1"])

	var zu := GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	for y in range(zu.map.size()):
		zu.map[y] = String(zu.map[y]).replace("D", "W").replace("F", "W")
	zu.doors = []
	var nach := GebaeudePruefung.laufwege("kiosk", zu)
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
	_pruefe("Editor: kiosk meldet alles erreichbar", editor._meldung.text == Texte.t("laufweg.ok"))
	editor._zid = "kuriositaet2"
	editor._daten = GebaeudeDatei.lade("res://gebaeude/kuriositaet2.json")
	editor._pruefen()
	_pruefe("Editor: kuriositaet2 meldet alles erreichbar", editor._meldung.text == Texte.t("laufweg.ok"))
	editor.queue_free()


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
