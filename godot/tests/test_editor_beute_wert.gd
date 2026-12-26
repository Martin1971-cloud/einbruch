extends SceneTree
## Der Wert jedes Beuteobjekts im Editor: die Eigenschaften zeigen den Wert des markierten Gegenstands, eine Änderung
## gilt nur für diesen Gegenstand und lässt sich rückgängig machen. Deko hat keinen Wert und bleibt unverändert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_eigenschaften.wert.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kiosk")
	var d: Dictionary = editor._daten
	var eins := _freies_feld(d, ".")
	GebaeudeBeute.setze(d, eins, ".", "tresor", 500)
	var zwei := _freies_feld(d, ".")
	GebaeudeBeute.setze(d, zwei, ".", "diamant", 2000)

	editor._waehle(eins)
	_pruefe("Die Eigenschaften zeigen den Wert des markierten Gegenstands", editor._eigenschaften.wert.value == 500)
	editor._eigenschaften.wert.value = 900
	_pruefe("Eine Änderung setzt den Wert am markierten Gegenstand", _wert(editor._daten, eins) == 900)
	_pruefe("Der andere Gegenstand behält seinen Wert", _wert(editor._daten, zwei) == 2000)
	editor._waehle(zwei)
	_pruefe("Die Eigenschaften zeigen danach den Wert des anderen Gegenstands", editor._eigenschaften.wert.value == 2000)
	editor._waehle(eins)
	_pruefe("Der geänderte Wert bleibt am Gegenstand", editor._eigenschaften.wert.value == 900)
	editor._rueckgaengig()
	_pruefe("Rückgängig stellt den alten Wert wieder her", _wert(editor._daten, eins) == 500)
	editor._wiederholen()
	editor._eigenschaften.wert.value = 950
	editor._eigenschaften.wert.value = 980
	editor._rueckgaengig()
	_pruefe("Mehrere Eingaben am selben Gegenstand sind ein Rückgängig-Schritt", _wert(editor._daten, eins) == 900)

	# Getippt ohne Eingabetaste: der Klick in den Grundriss übernimmt den Wert noch für den alten Gegenstand
	editor._waehle(zwei)
	var eingabe: LineEdit = editor._eigenschaften.wert.get_line_edit()
	eingabe.grab_focus()
	eingabe.text = "4050"
	editor._ansicht.grab_focus()
	_pruefe("Ein getippter Wert bleibt auch ohne Eingabetaste, auf den Euro genau", _wert(editor._daten, zwei) == 4050)
	editor._waehle(zwei)
	_pruefe("Die Infozeile nennt den Wert", editor._eigenschaften.info.text.contains(GameData.wert_text(4050, 2)))

	var deko := _freies_feld(editor._daten, ".")
	GebaeudeBeute.setze(editor._daten, deko, ".", _unbenutzte_beuteart(editor._daten), 500)
	GebaeudeBeute.eintrag_bei(editor._daten, deko)["leer"] = true
	editor._waehle(deko)
	editor._eigenschaften.wert.value = 7000
	_pruefe("Deko ohne Wert bleibt ohne Wert", _wert(editor._daten, deko) == 500)

	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Eine Beuteart, die im Gebäude noch nicht liegt.
func _unbenutzte_beuteart(d: Dictionary) -> String:
	var benutzt := {}
	for l in d.get("loot", []):
		benutzt[l.id] = true
	for id in GameData.ITEMS:
		if GameData.ITEMS[id].kat != "deko" and not benutzt.has(id) and GameData.ITEMS[id].unter != "gemaelde":
			return id
	return ""


func _wert(d: Dictionary, feld: Vector2i) -> int:
	return int(GebaeudeBeute.eintrag_bei(d, feld).value)


## Das erste Feld mit diesem Zeichen, auf dem noch keine Beute liegt.
func _freies_feld(d: Dictionary, zeichen: String) -> Vector2i:
	for y in range(d.map.size()):
		for x in range(String(d.map[y]).length()):
			var feld := Vector2i(x, y)
			if String(d.map[y][x]) == zeichen and GebaeudeBeute.eintrag_bei(d, feld).is_empty():
				return feld
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FEHL", name])
	if not ok:
		_fails += 1
