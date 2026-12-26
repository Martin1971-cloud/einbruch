extends SceneTree
## Treppen im Editor: zwei Stufen auf verschiedenen Etagen verbinden, prüfen und entfernen.
## Geprüft wird an kuriositaet (eine Kopie, nichts wird gespeichert).
## Aufruf: godot --headless --path . --script res://tests/test_editor_treppe.gd
var _fails := 0


func _init() -> void:
	var daten := _kopie("res://gebaeude/kuriositaet.json")
	var paar := _freies_paar(daten)
	_pruefe("Es gibt ein freies Feldpaar auf EG und OG", paar[0].x >= 0)
	var a: Vector2i = paar[0]
	var b: Vector2i = paar[1]
	var anzahl: int = daten.treppen.size()

	_pruefe("Zwei Stufen übereinander verbinden", GebaeudeTreppe.verbinde(daten, a, b) == "")
	_pruefe("Das Paar steht in der Treppenliste, EG zuerst", daten.treppen.size() == anzahl + 1 and daten.treppen[-1] == [a.x, a.y, b.x, b.y])
	_pruefe("Beide Stufen sind als T in der Karte", _zeichen(daten, a) == "T" and _zeichen(daten, b) == "T")
	_pruefe("Eine verbundene Stufe wird nicht noch einmal verbunden", GebaeudeTreppe.verbinde(daten, a, b) == "treppe.schon_verbunden")

	var andere_eg := _andere_feld_auf_eg(daten, a)
	_pruefe("Zwei Stufen auf derselben Etage werden abgelehnt", GebaeudeTreppe.verbinde(daten, a, andere_eg) == "treppe.gleiche_etage")

	var versetzt := _versetztes_feld_og(daten, a)
	_pruefe("Stufen an verschiedenen Stellen werden abgelehnt", GebaeudeTreppe.verbinde(daten, a, versetzt) == "treppe.nicht_uebereinander")

	var wand := _wand_ueber_begehbar(daten)
	_pruefe("Eine Wand als Stufe wird abgelehnt", wand[0].x >= 0 and GebaeudeTreppe.verbinde(daten, wand[0], wand[1]) == "treppe.nicht_begehbar")

	_pruefe("Treppe entfernen", GebaeudeTreppe.loesche(daten, a) == "")
	_pruefe("Entfernen nimmt das Paar aus der Liste", daten.treppen.size() == anzahl)
	_pruefe("Entfernen setzt die Stufen zurück auf Boden", _zeichen(daten, a) == "." and _zeichen(daten, b) == ".")
	_pruefe("Ohne Treppe gibt es nichts zu entfernen", GebaeudeTreppe.loesche(daten, Vector2i(0, 0)) == "treppe.keine_treppe")

	await _pruefe_editor(paar)

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_editor(paar: Array) -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._daten = _kopie("res://gebaeude/kuriositaet.json")
	editor._verlauf.leeren()
	var anzahl: int = editor._daten.treppen.size()
	editor._palette.kachel("treppe_start", "").button_pressed = true
	editor._klick(paar[0])
	editor._klick(paar[1])
	editor._werkzeuge.waehle("auswahl")
	_pruefe("Editor: zwei Klicks verbinden die Treppe", editor._daten.treppen.size() == anzahl + 1)
	_pruefe("Editor: die Verbindung ist rückgängig machbar", editor._verlauf.kann_zurueck())
	_aktion_auf(editor, paar[0], "treppe_entfernen", "")
	_pruefe("Editor: Entfernen nimmt die Treppe weg", editor._daten.treppen.size() == anzahl)
	editor._rueckgaengig()
	_pruefe("Editor: Rückgängig stellt die Treppe wieder her", editor._daten.treppen.size() == anzahl + 1)
	editor.queue_free()


func _kopie(pfad: String) -> Dictionary:
	return JSON.parse_string(JSON.stringify(GebaeudeDatei.lade(pfad)))


func _zeichen(daten: Dictionary, feld: Vector2i) -> String:
	return String(daten.map[feld.y])[feld.x]


## Ein Feld auf der EG, ein Feld auf der OG an derselben Stelle, beide frei.
func _freies_paar(daten: Dictionary) -> Array:
	var eg: Array = daten.floors[0].rows
	var og: Array = daten.floors[1].rows
	for y in range(int(eg[0]), int(eg[1])):
		for x in range(String(daten.map[y]).length()):
			var y_og := y + int(og[0]) - int(eg[0])
			if _zeichen(daten, Vector2i(x, y)) == "." and _zeichen(daten, Vector2i(x, y_og)) == ".":
				return [Vector2i(x, y), Vector2i(x, y_og)]
	return [Vector2i(-1, -1), Vector2i(-1, -1)]


func _andere_feld_auf_eg(daten: Dictionary, a: Vector2i) -> Vector2i:
	var eg: Array = daten.floors[0].rows
	for y in range(int(eg[0]), int(eg[1])):
		for x in range(String(daten.map[y]).length()):
			if x != a.x and _zeichen(daten, Vector2i(x, y)) == ".":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _versetztes_feld_og(daten: Dictionary, a: Vector2i) -> Vector2i:
	var og: Array = daten.floors[1].rows
	for y in range(int(og[0]), int(og[1])):
		for x in range(String(daten.map[y]).length()):
			if x != a.x and _zeichen(daten, Vector2i(x, y)) == ".":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Eine Wand auf der EG über einem begehbaren Feld auf der OG.
func _wand_ueber_begehbar(daten: Dictionary) -> Array:
	var eg: Array = daten.floors[0].rows
	var og: Array = daten.floors[1].rows
	for y in range(int(eg[0]), int(eg[1])):
		for x in range(String(daten.map[y]).length()):
			var y_og := y + int(og[0]) - int(eg[0])
			if _zeichen(daten, Vector2i(x, y)) == "W" and _zeichen(daten, Vector2i(x, y_og)) == ".":
				return [Vector2i(x, y), Vector2i(x, y_og)]
	return [Vector2i(-1, -1), Vector2i(-1, -1)]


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
