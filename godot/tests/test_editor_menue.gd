extends SceneTree
## Aktionsmenü im Editor: Gruppen enthalten Gruppen (Bauteile → Tür → Innentür, Beute → Kunst → Gemälde), der
## Rechtsklick auf ein Feld öffnet dasselbe Menü, und eine Schaltfläche in der Liste führt ihre Aktion aus.
## Gesperrte Aktionen bleiben sichtbar, sind abgeblendet und tun nichts. Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_menue.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet2")
	var wand := _feld_mit(editor, "W")
	var boden := _feld_mit(editor, ".")
	_pruefe_wand_menue(editor._aktionen(wand))
	var baum_boden: Array = editor._aktionen(boden)
	_pruefe_boden_menue(baum_boden)
	_pruefe_kategorien()
	_pruefe_knopf_setzt_beute(editor, boden)
	_pruefe_rechtsklick(editor, wand)
	_pruefe_gesperrt(editor)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Wand: Bauteile → Tür → Innentür und Außentür, Innentür mit Holz und Metall.
func _pruefe_wand_menue(baum_wand: Array) -> void:
	var tuer := _gruppe(baum_wand, Texte.t("editor.gruppe_bauteile"))
	_pruefe("Eine Wand hat im Menü die Gruppe Bauteile", not tuer.is_empty())
	var tuer_gruppe := _gruppe(tuer.get("kinder", []), Texte.t("editor.gruppe_tuer"))
	_pruefe("Bauteile enthält die Gruppe Tür", not tuer_gruppe.is_empty())
	var innen := _gruppe(tuer_gruppe.get("kinder", []), Texte.t("editor.gruppe_innentuer"))
	var aussen := _gruppe(tuer_gruppe.get("kinder", []), Texte.t("editor.gruppe_aussentuer"))
	_pruefe("Die Tür-Gruppe hat Innentür und Außentür", not innen.is_empty() and not aussen.is_empty())
	_pruefe("Innentür bietet Holz und Metall an", _blatt(innen.get("kinder", []), Texte.t("editor.material_holz")) and _blatt(innen.get("kinder", []), Texte.t("editor.material_stahl")))


## Boden: Beute → Kunst → Gemälde, Dekoration unter Einrichtung, keine doppelten Einträge.
func _pruefe_boden_menue(baum_boden: Array) -> void:
	var beute := _gruppe(baum_boden, Texte.t("editor.gruppe_beute"))
	var kunst := _gruppe(beute.get("kinder", []), Texte.t("editor.kat_kunst"))
	var gemaelde := _gruppe(kunst.get("kinder", []), Texte.t("beute.unter.gemaelde"))
	_pruefe("Kunst enthält die Untergruppe Gemälde mit dem Hafenbild", _blatt(gemaelde.get("kinder", []), Texte.t(GameData.ITEMS.gemaelde.name)))
	_pruefe("Keine Beute steht direkt in der Gruppe Beute", _direkte_blaetter(beute.get("kinder", [])).is_empty())
	var einrichtung := _gruppe(baum_boden, Texte.t("editor.gruppe_einrichtung"))
	_pruefe("Dekoration steht unter Einrichtung, nicht als eigene Gruppe auf oberster Ebene", not _gruppe(einrichtung.get("kinder", []), Texte.t("editor.kat_deko")).is_empty() and _gruppe(baum_boden, Texte.t("editor.kat_deko")).is_empty())
	_pruefe("Beute enthält keine Deko-Gegenstände", _gruppe(beute.get("kinder", []), Texte.t("editor.kat_deko")).is_empty())
	var namen := []
	for blatt in _blaetter(baum_boden):
		namen.append(blatt.name)
	_pruefe("Kein Eintrag steht im Menü doppelt", namen.size() == _eindeutig(namen).size())


## Jede Beuteart und jede Kategorie hat einen Namen im Text.
func _pruefe_kategorien() -> void:
	var kategorien := {}
	for id in GameData.ITEMS:
		kategorien[GameData.ITEMS[id].kat] = true
	for id in GameData.ITEMS:
		var unter: String = GameData.ITEMS[id].unter
		if unter != "":
			_pruefe("Untergruppe %s hat einen Namen" % unter, Texte.t("beute.unter.%s" % unter) != "beute.unter.%s" % unter)
	for kat in kategorien:
		_pruefe("Kategorie %s hat einen Namen" % kat, Texte.t("editor.kat_%s" % kat) != "editor.kat_%s" % kat)


## Eine Schaltfläche in der Liste setzt die Beute am Feld.
func _pruefe_knopf_setzt_beute(editor: Control, boden: Vector2i) -> void:
	editor._waehle(boden)
	_pruefe("Die Liste hat eine Schaltfläche je Aktion", _knopf_zaehlen(editor._menue_liste) == editor._aktion_liste.size())
	var knopf := _knopf(editor._menue_liste, Texte.t(GameData.ITEMS.gemaelde.name))
	_pruefe("Die Schaltfläche des Hafenbilds ist da", knopf != null)
	if knopf != null:
		knopf.pressed.emit()
	_pruefe("Eine Schaltfläche in der Liste setzt die Beute", GebaeudeBeute.eintrag_bei(editor._daten, boden).get("id", "") == "gemaelde")


## Rechtsklick markiert das Feld und öffnet das Menü; ohne Feld kein Menü.
func _pruefe_rechtsklick(editor: Control, wand: Vector2i) -> void:
	editor._waehle(wand)
	editor._ansicht.feld_rechtsgeklickt.emit(wand, Vector2i(120, 140))
	_pruefe("Rechtsklick markiert das Feld", editor._markiert == wand)
	_pruefe("Rechtsklick öffnet das Aktionsmenü", editor._aktion_menue.visible)
	editor._aktion_menue.hide()
	editor._ansicht.feld_rechtsgeklickt.emit(editor.OHNE_FELD, Vector2i(10, 10))
	_pruefe("Rechtsklick ohne Feld öffnet kein Menü", not editor._aktion_menue.visible)


## Gesperrte Aktionen sind in der Liste abgeblendet.
func _pruefe_gesperrt(editor: Control) -> void:
	var gesperrt := 0
	var passt := true
	for a in editor._aktion_liste:
		if not a.sperre:
			continue
		gesperrt += 1
		var b := _knopf(editor._menue_liste, a.name)
		passt = passt and b != null and b.modulate.a < 1.0
	_pruefe("Gesperrte Aktionen sind abgeblendet (%d Stück)" % gesperrt, passt)


func _feld_mit(editor: Control, zeichen: String) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		for x in range(editor._ansicht.zeilen[0].length()):
			var feld := Vector2i(x, y)
			if editor._zeichen_bei(feld) == zeichen:
				return feld
	return Vector2i(-1, -1)


## Die Gruppe mit diesem Namen in der Liste der Knoten, oder ein leeres Dictionary.
func _gruppe(knoten: Array, name: String) -> Dictionary:
	for k in knoten:
		if k.has("kinder") and k.name == name:
			return k
	return {}


## Alle Blätter unter den Knoten, auch in Untergruppen.
func _blaetter(knoten: Array) -> Array:
	var ergebnis := []
	for k in knoten:
		if k.has("kinder"):
			ergebnis.append_array(_blaetter(k.kinder))
		else:
			ergebnis.append(k)
	return ergebnis


## Nur die Blätter, die direkt in diesen Knoten stehen.
func _direkte_blaetter(knoten: Array) -> Array:
	return knoten.filter(func(k: Dictionary) -> bool: return not k.has("kinder"))


func _blatt(knoten: Array, name: String) -> bool:
	for k in _blaetter(knoten):
		if k.name == name:
			return true
	return false


## Die Schaltfläche mit diesem Text in der Liste. Gruppen tragen ein Dreieck davor und stimmen daher nie überein.
func _knopf(wurzel: Node, text: String) -> Button:
	if wurzel is Button and wurzel.text == text:
		return wurzel
	for kind in wurzel.get_children():
		var gefunden := _knopf(kind, text)
		if gefunden != null:
			return gefunden
	return null


func _eindeutig(namen: Array) -> Dictionary:
	var menge := {}
	for n in namen:
		menge[n] = true
	return menge


## Anzahl der Aktions-Schaltflächen (ohne die Gruppenköpfe, die einen Schalter haben).
func _knopf_zaehlen(wurzel: Node) -> int:
	var anzahl := 0
	for kind in wurzel.get_children():
		if kind is Button and not kind.toggle_mode:
			anzahl += 1
		anzahl += _knopf_zaehlen(kind)
	return anzahl


func _pruefe(name: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FEHL", name])
	if not ok:
		_fails += 1
