extends SceneTree
## Flächen im Editor: Boden, Pflaster, Außen- und Innenwand. Jede Fläche bietet nur Kacheln ihrer Art an,
## die Wahl wird in der Gebäudedatei gespeichert, Rückgängig stellt sie wieder her.
## Aufruf: godot --headless --path . --script res://tests/test_editor_oberflaeche.gd
var _fails := 0


func _init() -> void:
	_pruefe_listen()
	_pruefe_setze()
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	_pruefe_editor(editor)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1


func _pruefe_listen() -> void:
	var boden := GebaeudeOberflaeche.auswahl("boden")
	var vorplatz := GebaeudeOberflaeche.auswahl("vorplatz")
	var aussen := GebaeudeOberflaeche.auswahl("aussen")
	var wand := GebaeudeOberflaeche.auswahl("wand")
	_pruefe("Boden enthält Parkett", boden.has("parkett"))
	_pruefe("Boden enthält keinen Vorplatz", not boden.any(func(id: String) -> bool: return id.begins_with("vorplatz_")))
	_pruefe("Vorplatz enthält nur Pflaster mit Präfix", not vorplatz.is_empty() and vorplatz.all(func(id: String) -> bool: return id.begins_with("vorplatz_")))
	_pruefe("Außenwand enthält den Backstein", aussen.has("aussen_backstein"))
	_pruefe("Außenwand enthält kein Gras", not aussen.has("rasen"))
	_pruefe("Innenwand enthält den Kalkputz", wand.has("kalkputz"))
	_pruefe("Listen sind alphabetisch", boden == _sortiert(boden) and wand == _sortiert(wand))


func _sortiert(liste: Array) -> Array:
	var kopie := liste.duplicate()
	kopie.sort()
	return kopie


func _pruefe_setze() -> void:
	var d := {"oberflaeche": {"boden": "parkett"}}
	_pruefe("Eine passende Kachel wird gesetzt", GebaeudeOberflaeche.setze(d, "wand", "mauer") == "")
	_pruefe("Die Wand steht danach in der Datei", d.oberflaeche.wand == "mauer")
	_pruefe("Eine Kachel der falschen Art wird abgewiesen", GebaeudeOberflaeche.setze(d, "wand", "parkett") == "editor.flaeche_falsch")
	_pruefe("Die abgewiesene Wahl ändert nichts", not d.oberflaeche.has("wand") or d.oberflaeche.wand == "mauer")
	_pruefe("Eine unbekannte Fläche wird abgewiesen", GebaeudeOberflaeche.setze(d, "dach", "mauer") == "editor.flaeche_unbekannt")
	_pruefe("Leere Wahl entfernt die Angabe", GebaeudeOberflaeche.setze(d, "boden", "") == "" and not d.oberflaeche.has("boden"))
	var ohne := {}
	_pruefe("Eine Fläche ohne Liste bekommt die Angabe", GebaeudeOberflaeche.setze(ohne, "vorplatz", "vorplatz_sandstein") == "" and ohne.oberflaeche.vorplatz == "vorplatz_sandstein")


func _pruefe_editor(editor: Control) -> void:
	_pruefe("Der Rahmen hat je eine Auswahl für die vier Flächen", editor._flaechen.size() == GebaeudeOberflaeche.ROLLEN.size())
	editor._lade("kiosk")
	_pruefe("Die Auswahl zeigt die Wand des Kiosks", _gewaehlt(editor, "wand") == "kalkputz")
	_pruefe("Es gibt keine Kachel „Standard“ mehr", editor._flaechen.values().all(func(g): return g.get_buttons().all(func(k): return k.get_meta("id") != "")))
	_pruefe("Ohne Angabe beim Vorplatz ist nichts markiert", (editor._flaechen["vorplatz"] as ButtonGroup).get_pressed_button() == null)
	editor._daten.oberflaeche.erase("boden")
	editor._zeige_flaechen()
	_pruefe("Ohne Angabe ist die Vorgabe des Spiels markiert", _gewaehlt(editor, "boden") == GameData.OBERFLAECHE_STANDARD.boden)
	var vorher := EditorVerlauf.kopie(editor._daten)
	editor._setze_flaeche("wand", "mauer")
	_pruefe("Die Änderung steht in den Gebäudedaten", editor._daten.oberflaeche.wand == "mauer")
	_pruefe("Die Änderung ist rückgängig machbar", editor._verlauf.kann_zurueck())
	editor._rueckgaengig()
	_pruefe("Rückgängig stellt die Wand wieder her", editor._daten.oberflaeche.wand == vorher.oberflaeche.wand)
	_pruefe("Die Auswahl zeigt nach Rückgängig wieder den alten Wert", _gewaehlt(editor, "wand") == "kalkputz")


func _gewaehlt(editor: Control, rolle: String) -> String:
	var knopf: BaseButton = (editor._flaechen[rolle] as ButtonGroup).get_pressed_button()
	return str(knopf.get_meta("id"))
