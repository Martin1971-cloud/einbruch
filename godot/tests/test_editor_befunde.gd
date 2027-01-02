extends SceneTree
## Prüfhinweise im Editor: „Prüfen“ zeigt alle als Liste, ein Klick springt zum Feld, die Liste folgt Änderungen.
## Aufruf: godot --headless --path . --script res://tests/test_editor_befunde.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("testhaus")
	var liste: EditorBefunde = editor._befunde
	_pruefe("Anfangs liegen die Eigenschaften vorn, die Befunde dahinter", not liste.visible and editor._eigenschaften.visible)

	# Eine Tür in der oberen linken Ecke des Obergeschosses ist ein sicherer Fehler (A01)
	var ecke := _ecke(editor, int(editor._daten.floors[1].rows[0]))
	editor._setze_zeichen(editor._daten, ecke, "D")
	editor._pruefen()
	var erwartet := Regeln.pruefe("testhaus", editor._daten)
	_pruefe("Die Liste zeigt jeden Hinweis", liste.visible and liste.eintraege.size() == erwartet.size())
	_pruefe("Der Reiter nennt die Anzahl", editor._rechts.register.karten.befunde.text == Texte.t("editor.befunde_titel") % erwartet.size())
	_pruefe("Fehler stehen oben", liste.eintraege[0].text.begins_with(Texte.t("editor.befund_fehler")))
	var treffer: Button = null
	for b in liste.eintraege:
		if b.text.contains(Texte.t("regel.a01")) and b.text.ends_with(Texte.t(editor._daten.floors[1].name)):
			treffer = b
	_pruefe("Der Hinweis nennt die Etage und keine Koordinaten", treffer != null and not treffer.text.contains("["))
	editor._zeige_etage(0)
	treffer.pressed.emit()
	_pruefe("Ein Klick zeigt die Etage und markiert das Feld", editor._etage == 1 and editor._markiert == ecke)

	editor._fuehre_aus(ecke, editor._aktion(ecke, "zeichen", "W", "Wand"))
	await process_frame
	_pruefe("Nach der Korrektur ist der Hinweis aus der Liste", liste.eintraege.all(func(b): return not b.text.contains(Texte.t("regel.a01"))))
	# Beim Malen prüft die Liste erst am Ende des Strichs
	editor._werkzeuge.waehle("wand")
	var vorher := liste.eintraege.duplicate()
	var frei := Vector2i(int(ecke.x) + 3, ecke.y + 3)
	_maus(editor._ansicht, frei, true)
	await process_frame
	_pruefe("Während des Strichs bleibt die Liste stehen", liste.eintraege == vorher)
	_maus(editor._ansicht, frei, false)
	await process_frame
	_pruefe("Nach dem Strich ist sie neu geprüft", liste.eintraege != vorher or vorher.is_empty())
	editor._lade("kuriositaet")
	editor._zid = "entwurf"  # Ein Neubau steht noch nicht in der Polizeitabelle
	editor._pruefen()
	var ohne_polizei: Array = liste.eintraege.filter(func(b): return b.text.contains(Texte.t("regel.b03")))
	_pruefe("Eine fehlende Polizeizeit ist ein Hinweis, kein Fehler", ohne_polizei.size() == 1 and ohne_polizei[0].text.begins_with(Texte.t("editor.befund_hinweis")))
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _maus(ansicht: GrundrissAnsicht, feld: Vector2i, gedrueckt: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = gedrueckt
	e.position = (Vector2(feld - Vector2i(0, ansicht.von)) + Vector2(0.5, 0.5)) * GrundrissAnsicht.FELD * ansicht.zoom
	ansicht._gui_input(e)


func _ecke(editor: Control, ab: int) -> Vector2i:
	var karte: Array = editor._daten.map
	for y in range(ab, karte.size()):
		var x := String(karte[y]).find("W")
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i.ZERO


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
