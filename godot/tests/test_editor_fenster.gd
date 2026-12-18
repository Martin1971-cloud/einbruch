extends SceneTree
## Einbruchssicheres Glas: der Schalter am Fenster, seine Wirkung auf die Laufwege-Prüfung, und der Ablauf im Editor.
## Es wird nichts gespeichert. Aufruf: godot --headless --path . --script res://tests/test_editor_fenster.gd
var _fails := 0


func _init() -> void:
	var k2 := _kopie("res://gebaeude/kuriositaet2.json")
	var fenster := Vector2i(4, 9)
	_pruefe("Ein Fenster ist standardmäßig einbrechbar", not GebaeudeFenster.ist_sicher(k2, fenster))
	_pruefe("Der Schalter lässt sich auf sicher setzen", GebaeudeFenster.setze_sicher(k2, fenster, true) == "")
	_pruefe("Das Fenster ist danach sicher", GebaeudeFenster.ist_sicher(k2, fenster))
	_pruefe("Auf einem Feld ohne Fenster gibt es keinen Schalter", GebaeudeFenster.setze_sicher(k2, Vector2i(0, 0), true) == "fenster.kein_fenster")

	_pruefe_laufweg()
	await _pruefe_editor()

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Ohne Eingangstür: Das Innere ist nur über Fenster erreichbar. Einbrechbare Fenster öffnen den Zugang,
## einbruchssichere nicht.
func _pruefe_laufweg() -> void:
	var zu := _kopie("res://gebaeude/kiosk.json")
	var tueren := []
	for t in zu.doors:
		if t.get("kind", "") != "glas":
			tueren.append(t)
	for y in range(zu.map.size()):
		zu.map[y] = String(zu.map[y]).replace("D", "W")
	for t in tueren:
		zu.doors.erase(t)
	_pruefe("Kiosk: ein Fenster ist vorhanden", _anzahl_glas(zu) > 0)
	_pruefe("Einbrechbares Fenster öffnet den Zugang", GebaeudePruefung.laufwege("kiosk", zu).is_empty())
	for t in zu.doors:
		t["sicher"] = true
	_pruefe("Einbruchssicheres Fenster öffnet den Zugang nicht", not GebaeudePruefung.laufwege("kiosk", zu).is_empty())


func _pruefe_editor() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._zid = "kuriositaet2"
	editor._daten = _kopie("res://gebaeude/kuriositaet2.json")
	editor._verlauf.leeren()
	for i in range(editor._werkzeug.item_count):
		if editor._werkzeug.get_item_metadata(i) == "fenster_sicher":
			editor._werkzeug.select(i)
	var wand := _erste_wand(editor._daten)
	_pruefe("Es gibt eine Wand zum Testen", wand.x >= 0)
	editor._klick(wand, true)
	_pruefe("Editor: auf der Wand entsteht ein Fenster", String(editor._daten.map[wand.y])[wand.x] == "F")
	_pruefe("Editor: das neue Fenster ist einbruchssicher", GebaeudeFenster.ist_sicher(editor._daten, wand))
	editor._klick(wand, true)
	_pruefe("Editor: ein zweiter Klick schaltet auf einbrechbar", not GebaeudeFenster.ist_sicher(editor._daten, wand))
	editor._rueckgaengig()
	_pruefe("Editor: Rückgängig stellt den Schalter wieder her", GebaeudeFenster.ist_sicher(editor._daten, wand))
	editor._klick(_freies_feld(editor._daten), true)
	_pruefe("Editor: auf dem Boden kommt eine Meldung", editor._meldung.text == Texte.t("fenster.keine_wand"))
	editor.queue_free()


func _kopie(pfad: String) -> Dictionary:
	return JSON.parse_string(JSON.stringify(GebaeudeDatei.lade(pfad)))


func _anzahl_glas(daten: Dictionary) -> int:
	var n := 0
	for y in range(daten.map.size()):
		n += String(daten.map[y]).count("F")
	return n


func _erste_wand(daten: Dictionary) -> Vector2i:
	for y in range(daten.map.size()):
		var zeile: String = daten.map[y]
		for x in range(zeile.length()):
			if zeile[x] == "W":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _freies_feld(daten: Dictionary) -> Vector2i:
	for y in range(daten.map.size()):
		var zeile: String = daten.map[y]
		for x in range(zeile.length()):
			if zeile[x] == ".":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
