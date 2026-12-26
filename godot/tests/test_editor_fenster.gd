extends SceneTree
## Einbruchssicheres Glas: der Schalter am Fenster, seine Wirkung auf die Laufwege-Prüfung, und der Ablauf im Editor.
## Es wird nichts gespeichert. Aufruf: godot --headless --path . --script res://tests/test_editor_fenster.gd
var _fails := 0


func _init() -> void:
	var k2 := _kopie("res://gebaeude/kuriositaet.json")
	var fenster := Vector2i(17, 6)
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
	_pruefe("Einbrechbares Fenster öffnet den Zugang", Regeln.laufwege("kiosk", zu).is_empty())
	for t in zu.doors:
		t["sicher"] = true
	_pruefe("Einbruchssicheres Fenster öffnet den Zugang nicht", not Regeln.laufwege("kiosk", zu).is_empty())


func _pruefe_editor() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._zid = "kuriositaet"
	editor._daten = _kopie("res://gebaeude/kuriositaet.json")
	editor._verlauf.leeren()
	var wand := Vector2i(4, 1)  # Außenwand ohne Ecke in der Nähe: ein Fenster hier ist nach A01/A02 erlaubt
	_pruefe("Es gibt eine Wand zum Testen", wand.x >= 0)
	_aktion_auf(editor, wand, "fenster_sicher", "")
	_pruefe("Editor: auf der Wand entsteht ein Fenster", String(editor._daten.map[wand.y])[wand.x] == "F")
	_pruefe("Editor: das neue Fenster ist einbruchssicher", GebaeudeFenster.ist_sicher(editor._daten, wand))
	_aktion_auf(editor, wand, "schalter", "")
	_pruefe("Editor: ein zweiter Klick schaltet auf einbrechbar", not GebaeudeFenster.ist_sicher(editor._daten, wand))
	editor._rueckgaengig()
	_pruefe("Editor: Rückgängig stellt den Schalter wieder her", GebaeudeFenster.ist_sicher(editor._daten, wand))
	var boden := _freies_feld(editor._daten)
	var kachel: Dictionary = editor._palette.kachel("fenster_sicher", "").get_meta("eintrag")
	_pruefe("Editor: auf dem Boden geht kein Fenster", EditorPalette.sperrgrund(kachel, editor._zeichen_bei(boden), false) == "editor.nur_wand")
	editor.queue_free()


func _kopie(pfad: String) -> Dictionary:
	return JSON.parse_string(JSON.stringify(GebaeudeDatei.lade(pfad)))


func _anzahl_glas(daten: Dictionary) -> int:
	var n := 0
	for y in range(daten.map.size()):
		n += String(daten.map[y]).count("F")
	return n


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


## Wie der Bauherr: eine Kachel der Leiste wählen und ins Feld klicken, sonst den Knopf zum angeklickten Objekt drücken.
func _aktion_auf(editor: Control, feld: Vector2i, art: String, param: String) -> void:
	var kachel: Button = editor._palette.kachel(art, param)
	if kachel != null:
		kachel.button_pressed = true
		editor._klick(feld)
		editor._werkzeuge.waehle("auswahl")
		return
	editor._waehle(feld)
	for i in range(editor._aktion_liste.size()):
		if editor._aktion_liste[i].kind == art and editor._aktion_liste[i].param == param:
			editor._aktion_gewaehlt(i)
			return
