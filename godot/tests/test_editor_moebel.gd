extends SceneTree
## Möbel im Editor: setzen auf freien Boden, Ablehnen auf belegten Feldern, Entfernen, Beute schützen,
## und der Ablauf im Editor mit Rückgängig. Geprüft wird an einer Kopie von kuriositaet, nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_moebel.gd
var _fails := 0


func _init() -> void:
	var daten: Dictionary = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	var frei := _erstes_freie_feld(daten)
	_pruefe("Es gibt ein freies Feld", frei.x >= 0)
	_pruefe("Möbel auf freiem Boden setzen", GebaeudeMoebel.setze(daten, frei, "N") == "")
	_pruefe("Das Zeichen steht in der Karte", _zeichen(daten, frei) == "N")
	_pruefe("Auf ein belegtes Feld wird nicht gesetzt", GebaeudeMoebel.setze(daten, frei, "R") == "moebel.nicht_frei")
	_pruefe("Ein unbekanntes Zeichen wird abgelehnt", GebaeudeMoebel.setze(daten, _erstes_freie_feld(daten), "Q") == "moebel.unbekannt")
	_pruefe("Ein Möbel wird entfernt", GebaeudeMoebel.entferne(daten, frei) == "")
	_pruefe("Nach dem Entfernen ist der Boden wieder frei", _zeichen(daten, frei) == ".")
	_pruefe("Ohne Möbel gibt es nichts zu entfernen", GebaeudeMoebel.entferne(daten, frei) == "moebel.kein_moebel")

	var beute: Vector2i = _beute_feld(daten)
	_pruefe("Es gibt ein Beuteobjekt auf einem Möbel", beute.x >= 0)
	_pruefe("Beute schützt ihr Möbel vor dem Entfernen", GebaeudeMoebel.entferne(daten, beute) == "moebel.beute_dort")
	_pruefe("Die Beute-Zelle bleibt unverändert", _zeichen(daten, beute) != ".")

	await _pruefe_editor()

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_editor() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._daten = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	editor._verlauf.leeren()
	var frei := _erstes_freie_feld(editor._daten)
	var pflanze: Button = editor._palette.kachel("moebel", "N")
	_pruefe("Die Leiste hat eine Kachel für die Pflanze", pflanze != null)
	pflanze.button_pressed = true
	editor._klick(frei)
	_pruefe("Editor: Kachel und Klick setzen die Pflanze", _zeichen(editor._daten, frei) == "N")
	_pruefe("Editor: Zum angeklickten Möbel gibt es „Entfernen“", editor._aktion_liste.any(func(a: Dictionary) -> bool: return a.kind == "moebel_entfernen"))
	editor._fuehre_aus(frei, {"kind": "moebel_entfernen", "param": "", "name": "Entfernen"})
	_pruefe("Editor: Möbel entfernen nimmt es weg", _zeichen(editor._daten, frei) == ".")
	editor._rueckgaengig()
	_pruefe("Editor: Rückgängig bringt das Möbel zurück", _zeichen(editor._daten, frei) == "N")
	editor.queue_free()


func _zeichen(daten: Dictionary, feld: Vector2i) -> String:
	return String(daten.map[feld.y])[feld.x]


func _erstes_freie_feld(daten: Dictionary) -> Vector2i:
	for y in range(daten.map.size()):
		var zeile: String = daten.map[y]
		for x in range(zeile.length()):
			if zeile[x] == "." and _gebaeude_innen(daten, Vector2i(x, y)) and GebaeudeDeko.eintrag_bei(daten, Vector2i(x, y)).is_empty() and GebaeudeBeute.eintrag_bei(daten, Vector2i(x, y)).is_empty():
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Ein Feld, das innerhalb des Gebäudes liegt: nicht ganz am Rand der Karte.
func _gebaeude_innen(daten: Dictionary, feld: Vector2i) -> bool:
	return feld.x > 0 and feld.y > 0 and feld.y < daten.map.size() - 1 and feld.x < String(daten.map[feld.y]).length() - 1


func _beute_feld(daten: Dictionary) -> Vector2i:
	for l in daten.loot:
		var feld := Vector2i(int(l.pos[0]), int(l.pos[1]))
		if _zeichen(daten, feld) in GebaeudeMoebel.CODES:
			return feld
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
