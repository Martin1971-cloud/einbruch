extends SceneTree
## Die Leiste links im Editor: beim Öffnen zu, eine gewählte Kachel setzt per Klick oder Zug, Werkzeug und Kachel
## sind nie zugleich aktiv, Rechtsklick und Esc beenden das Setzen. Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_palette.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet2")
	var leiste: EditorPalette = editor._palette
	_pruefe("Beim Öffnen ist alles zugeklappt", leiste.offen == "" and EditorPalette.KATEGORIEN.all(func(k): return not leiste.inhalte[k].is_visible_in_tree()))
	leiste.kategorie_knoepfe.moebel.pressed.emit()
	_pruefe("Ein Klick klappt genau eine Kategorie auf", leiste.inhalte.moebel.is_visible_in_tree() and not leiste.inhalte.bauen.is_visible_in_tree())
	leiste.kategorie_knoepfe.moebel.pressed.emit()
	_pruefe("Ein zweiter Klick klappt sie zu", not leiste.inhalte.moebel.is_visible_in_tree())
	var ohne_bild := leiste.kacheln.filter(func(k): return k.find_children("*", "TextureRect", true, false)[0].texture == null).map(func(k): return k.get_meta("name"))
	_pruefe("Jede Kachel hat ein Bild: %s" % [ohne_bild], ohne_bild.is_empty())

	var boden := _freies_feld(editor)
	var pflanze := leiste.kachel("moebel", "N")
	pflanze.button_pressed = true
	_pruefe("Mit gewählter Kachel ist kein Werkzeug aktiv", editor._werkzeuge.aktiv == "" and editor._werkzeuge.knoepfe.values().all(func(b): return not b.button_pressed))
	editor._klick(boden)
	_pruefe("Der Klick setzt die Kachel", editor._zeichen_bei(boden) == "N")
	editor._klick(boden)
	_pruefe("Auf einem belegten Feld steht der Grund in der Meldung", editor._meldung.text == Texte.t("moebel.nicht_frei"))
	editor._rechtsklick(boden)
	_pruefe("Rechtsklick beendet das Setzen", editor._pinsel.is_empty() and editor._werkzeuge.aktiv == "auswahl" and not pflanze.button_pressed)

	pflanze.button_pressed = true
	editor._werkzeuge.waehle("loeschen")
	_pruefe("Ein Werkzeug löst die Kachel ab", editor._pinsel.is_empty() and not pflanze.button_pressed)
	pflanze.button_pressed = true
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	editor._input(esc)
	_pruefe("Esc beendet das Setzen", editor._pinsel.is_empty() and editor._werkzeuge.aktiv == "auswahl")

	leiste.kachel("zeichen", "W").button_pressed = true
	_pruefe("Wände werden gezogen", editor._ansicht.malen)
	var frei := _freie_reihe(editor)
	editor._ansicht.strich_begonnen.emit()
	for i in 3:
		editor._male(frei + Vector2i(i, 0))
	editor._ansicht.strich_beendet.emit()
	_pruefe("Ein Zug setzt mehrere Wände", [0, 1, 2].all(func(i): return editor._zeichen_bei(frei + Vector2i(i, 0)) == "W"))
	editor._rueckgaengig()
	_pruefe("Der Zug ist ein Schritt im Verlauf", [0, 1, 2].all(func(i): return editor._zeichen_bei(frei + Vector2i(i, 0)) == "."))

	var bild := leiste.kachel("beute_setzen", "gemaelde")
	bild.button_pressed = true
	_pruefe("Mit gewählter Beute steht rechts der Wert für die nächste", editor._eigenschaften.neu_block.visible)
	editor._eigenschaften.wert_neu.value = 4200
	var wandfeld := _an_der_wand(editor)
	editor._daten.loot = editor._daten.loot.filter(func(l): return l.id != "gemaelde")
	editor._klick(wandfeld)
	var eintrag := GebaeudeBeute.eintrag_bei(editor._daten, wandfeld)
	_pruefe("Beute bekommt den eingestellten Wert", eintrag.get("id", "") == "gemaelde" and int(eintrag.value) == 4200)
	_pruefe("Zum angeklickten Gegenstand gibt es „Entfernen“", editor._aktion_liste.any(func(a): return a.kind == "beute_entfernen"))
	bild.button_pressed = false
	_pruefe("Nochmal auf die Kachel hebt die Wahl auf", editor._pinsel.is_empty() and editor._werkzeuge.aktiv == "auswahl")
	_pruefe("Ohne Beute-Kachel verschwindet der Wert für neue Beute", not editor._eigenschaften.neu_block.visible)
	_pruefe_eigenschaften(editor, wandfeld)
	_pruefe_namen()
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Das Feld rechts: Name, Wert und Aktionen des angeklickten Stücks, mit Grund bei Gesperrtem.
func _pruefe_eigenschaften(editor: Control, beutefeld: Vector2i) -> void:
	var feld: EditorEigenschaften = editor._eigenschaften
	editor._waehle(beutefeld)
	_pruefe("Rechts stehen Name und Wert des Gegenstands", feld.titel.text == Texte.t(GameData.ITEMS.gemaelde.name) and feld.wert_block.visible and feld.wert.value == 4200)
	editor._waehle(editor.OHNE_FELD)
	_pruefe("Ohne Feld steht dort nur der Hinweis", feld.titel.text == Texte.t("editor.nichts_gewaehlt") and not feld.wert_block.visible)
	var moebel := _freies_feld(editor)
	GebaeudeMoebel.setze(editor._daten, moebel, "N")
	GebaeudeBeute.setze(editor._daten, moebel, "N", "tresor", 100)
	editor._waehle(moebel)
	var texte := feld.knoepfe.get_children().filter(func(k): return k is Label).map(func(k): return k.text)
	_pruefe("Ein gesperrter Knopf nennt seinen Grund darunter: %s" % [texte], not texte.is_empty() and texte.all(func(t): return t != ""))


## Jede Kategorie und Untergruppe aus den Spieldaten hat eine Überschrift im Text.
func _pruefe_namen() -> void:
	var fehlt := {}
	for id in GameData.ITEMS:
		var it: Dictionary = GameData.ITEMS[id]
		if Texte.t("editor.kat_%s" % it.kat) == "editor.kat_%s" % it.kat:
			fehlt[it.kat] = true
		if it.unter != "" and Texte.t("beute.unter.%s" % it.unter) == "beute.unter.%s" % it.unter:
			fehlt[it.unter] = true
	_pruefe("Jede Kategorie hat einen Namen: %s" % [fehlt.keys()], fehlt.is_empty())


func _freies_feld(editor: Control) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		for x in String(editor._daten.map[y]).length():
			var f := Vector2i(x, y)
			if editor._zeichen_bei(f) == "." and GebaeudeBeute.eintrag_bei(editor._daten, f).is_empty():
				return f
	return Vector2i(-1, -1)


func _freie_reihe(editor: Control) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		var x := String(editor._daten.map[y]).find("...")
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


func _an_der_wand(editor: Control) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		for x in String(editor._daten.map[y]).length():
			var f := Vector2i(x, y)
			if editor._zeichen_bei(f) == "." and GebaeudeBeute.wand_blick(editor._daten, f) != "" and GebaeudeBeute.eintrag_bei(editor._daten, f).is_empty():
				return f
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
