extends SceneTree
## Aktionsmenü im Editor: Gruppen sind Untermenüs (Bauteile → Tür → Innentür, Beute → Kunst → Gemälde),
## der Rechtsklick auf ein Feld öffnet dasselbe Menü, und eine Aktion im Untermenü führt sie aus.
## Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_menue.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet2")
	var wand := _feld_mit(editor, "W")
	var boden := _feld_mit(editor, ".")

	editor._waehle(wand)
	var tuer := _untermenue(editor._aktion_menue, Texte.t("editor.gruppe_bauteile"))
	_pruefe("Eine Wand hat im Menü die Gruppe Bauteile", tuer != null)
	var tuer_gruppe := _untermenue(tuer, Texte.t("editor.gruppe_tuer")) if tuer else null
	_pruefe("Bauteile enthält die Gruppe Tür", tuer_gruppe != null)
	var innen := _untermenue(tuer_gruppe, Texte.t("editor.gruppe_innentuer")) if tuer_gruppe else null
	var aussen := _untermenue(tuer_gruppe, Texte.t("editor.gruppe_aussentuer")) if tuer_gruppe else null
	_pruefe("Die Tür-Gruppe hat Innentür und Außentür", innen != null and aussen != null)
	_pruefe("Innentür bietet Holz und Metall an", innen != null and _eintrag(innen, Texte.t("editor.material_holz")) >= 0 and _eintrag(innen, Texte.t("editor.material_stahl")) >= 0)

	editor._waehle(boden)
	var beute := _untermenue(editor._aktion_menue, Texte.t("editor.gruppe_beute"))
	var kunst := _untermenue(beute, Texte.t("editor.kat_kunst")) if beute else null
	var gemaelde := _untermenue(kunst, Texte.t("beute.unter.gemaelde")) if kunst else null
	_pruefe("Kunst enthält die Untergruppe Gemälde mit dem Hafenbild", gemaelde != null and _eintrag(gemaelde, Texte.t(GameData.ITEMS.gemaelde.name)) >= 0)
	_pruefe("Keine Beute steht direkt in der Gruppe Beute", beute != null and _eintrag_ohne_menue(beute) == 0)
	var einrichtung := _untermenue(editor._aktion_menue, Texte.t("editor.gruppe_einrichtung"))
	_pruefe("Dekoration steht unter Einrichtung", einrichtung != null and _untermenue(einrichtung, Texte.t("editor.kat_deko")) != null)
	_pruefe("Dekoration steht nicht unter Beute", beute != null and _untermenue(beute, Texte.t("editor.kat_deko")) == null)

	var kategorien := {}
	for id in GameData.ITEMS:
		kategorien[GameData.ITEMS[id].kat] = true
	for id in GameData.ITEMS:
		var unter: String = GameData.ITEMS[id].unter
		if unter != "":
			_pruefe("Untergruppe %s hat einen Namen" % unter, Texte.t("beute.unter.%s" % unter) != "beute.unter.%s" % unter)
	for kat in kategorien:
		_pruefe("Kategorie %s hat einen Namen" % kat, Texte.t("editor.kat_%s" % kat) != "editor.kat_%s" % kat)

	var nr := _eintrag(gemaelde, Texte.t(GameData.ITEMS.gemaelde.name))
	gemaelde.id_pressed.emit(gemaelde.get_item_id(nr))
	_pruefe("Eine Aktion im Untermenü setzt die Beute", GebaeudeBeute.eintrag_bei(editor._daten, boden).get("id", "") == "gemaelde")

	editor._waehle(wand)
	editor._ansicht.feld_rechtsgeklickt.emit(wand, Vector2i(120, 140))
	_pruefe("Rechtsklick markiert das Feld", editor._markiert == wand)
	_pruefe("Rechtsklick öffnet das Aktionsmenü", editor._aktion_menue.visible)
	editor._aktion_menue.hide()
	editor._ansicht.feld_rechtsgeklickt.emit(editor.OHNE_FELD, Vector2i(10, 10))
	_pruefe("Rechtsklick ohne Feld öffnet kein Menü", not editor._aktion_menue.visible)

	editor._waehle(wand)
	var grau_passt := true
	for paar in _alle_eintraege(editor._aktion_menue):
		grau_passt = grau_passt and paar[1] == editor._aktion_liste[paar[0]].sperre
	_pruefe("Im Menü ist genau das ausgegraut, was gesperrt ist", grau_passt)

	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _feld_mit(editor: Control, zeichen: String) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		for x in range(editor._ansicht.zeilen[0].length()):
			var feld := Vector2i(x, y)
			if editor._zeichen_bei(feld) == zeichen:
				return feld
	return Vector2i(-1, -1)


## Das Untermenü mit diesem Titel, oder null.
func _untermenue(menue: PopupMenu, titel: String) -> PopupMenu:
	for i in range(menue.item_count):
		if menue.get_item_text(i) == titel:
			return menue.get_item_submenu_node(i)
	return null


## Die Nummer des Eintrags mit diesem Text im Menü, oder -1.
func _eintrag(menue: PopupMenu, text: String) -> int:
	for i in range(menue.item_count):
		if menue.get_item_text(i) == text:
			return i
	return -1


## Alle Blätter des Menüs als [Nummer, ausgegraut]-Paare, über alle Untermenüs.
func _alle_eintraege(menue: PopupMenu) -> Array:
	var paare := []
	for i in range(menue.item_count):
		var untermenue := menue.get_item_submenu_node(i)
		if untermenue:
			paare.append_array(_alle_eintraege(untermenue))
		else:
			paare.append([menue.get_item_id(i), menue.is_item_disabled(i)])
	return paare


## Anzahl der Einträge ohne Untermenü.
func _eintrag_ohne_menue(menue: PopupMenu) -> int:
	var anzahl := 0
	for i in range(menue.item_count):
		if menue.get_item_submenu_node(i) == null and not menue.is_item_separator(i):
			anzahl += 1
	return anzahl


func _pruefe(name: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FEHL", name])
	if not ok:
		_fails += 1
