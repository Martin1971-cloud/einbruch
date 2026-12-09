class_name RaumEditor
extends Control
## Raumeditor für die Einrichtung ohne Beute (DEKO-Liste eines Ziels). Entwurfswerkzeug, nicht Teil des Spiels.
## Starten: godot --path godot res://scenes/tools/raum_editor.tscn
## Links der Grundriss: Ziehen verschiebt ein Stück und rastet ein. Rechts die Liste, das Eigenschaftenfeld
## (Blick, Lage) und Rückgängig/Wiederholen. Strg+S schreibt die Lage in scripts/data.gd.

const ZIEL := "kuriositaet"
const DATEI := "res://scripts/data.gd"
const SEITE_BREITE := 300.0
const KIND_NAMEN := {
	"tisch": "Tisch", "stuhl": "Stuhl", "sessel": "Sessel", "pflanze": "Pflanze",
	"rundtisch": "Rundtisch", "regal": "Regal", "bild": "Wandbild",
}
const HINWEIS := "Ziehen: verschieben · R: Blick · Pfeile: Schritt · Strg+Z / Strg+Y: zurück / vor · Esc: abwählen · Strg+S: speichern"

var _target: Dictionary = {}
var _eintraege: Array = []  # Arbeitskopie der DEKO-Liste; nur rect und blick werden geändert
var _rueckverlauf: Array = []  # Zustände vor jeder Änderung, für Rückgängig
var _vorverlauf: Array = []  # zurückgenommene Zustände, für Wiederholen
var _auswahl := -1
var _geaendert := false
var _in_zug := false  # ein Ziehen mit der Maus läuft: alle Schritte des Zugs ergeben einen Rückgängig-Schritt
var _status := ""

var _leinwand: RaumLeinwand
var _liste: ItemList
var _art: Label
var _blick_zeile: HBoxContainer
var _blick: OptionButton
var _x: SpinBox
var _y: SpinBox
var _rueck_knopf: Button
var _vor_knopf: Button
var _status_anzeige: Label


func _ready() -> void:
	_target = GameData.TARGETS[ZIEL]
	_eintraege = (GameData.DEKO.get(ZIEL, []) as Array).duplicate(true)
	_baue_oberflaeche()
	_leinwand.einrichten(_target, _eintraege)
	_status = "%d Einrichtungsstücke geladen" % _eintraege.size()
	_aktualisiere()


func _baue_oberflaeche() -> void:
	var haupt := HBoxContainer.new()
	haupt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(haupt)
	_leinwand = RaumLeinwand.new()
	_leinwand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leinwand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_leinwand.mouse_filter = Control.MOUSE_FILTER_STOP
	haupt.add_child(_leinwand)
	_leinwand.auswahl_gewaehlt.connect(_waehle)
	_leinwand.verschoben.connect(_lage_setzen_zug)
	_leinwand.verschieben_beendet.connect(func() -> void: _in_zug = false)

	var seite := VBoxContainer.new()
	seite.custom_minimum_size.x = SEITE_BREITE
	haupt.add_child(seite)

	seite.add_child(_schrift("Einrichtung", 16))
	_liste = ItemList.new()
	_liste.custom_minimum_size.y = 180
	_liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	seite.add_child(_liste)
	_liste.item_selected.connect(_waehle)

	seite.add_child(HSeparator.new())
	seite.add_child(_schrift("Auswahl", 16))
	_art = _schrift("", 14)
	seite.add_child(_art)

	_blick_zeile = HBoxContainer.new()
	_blick_zeile.add_child(_schrift("Blick", 14))
	_blick = OptionButton.new()
	for b in RaumDaten.BLICKE:
		_blick.add_item(_blick_name(b))
	_blick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blick.item_selected.connect(_blick_gewaehlt)
	_blick_zeile.add_child(_blick)
	seite.add_child(_blick_zeile)

	_x = _zahlenfeld("Lage x", seite)
	_y = _zahlenfeld("Lage y", seite)
	_x.value_changed.connect(func(_v: float) -> void: _lage_aus_feldern())
	_y.value_changed.connect(func(_v: float) -> void: _lage_aus_feldern())

	seite.add_child(HSeparator.new())
	var knoepfe := HBoxContainer.new()
	_rueck_knopf = Button.new()
	_rueck_knopf.text = "Rückgängig"
	_rueck_knopf.pressed.connect(_rueckgaengig)
	knoepfe.add_child(_rueck_knopf)
	_vor_knopf = Button.new()
	_vor_knopf.text = "Wiederholen"
	_vor_knopf.pressed.connect(_wiederherstellen)
	knoepfe.add_child(_vor_knopf)
	seite.add_child(knoepfe)

	var speichern := Button.new()
	speichern.text = "Speichern (Strg+S)"
	speichern.pressed.connect(_speichern)
	seite.add_child(speichern)

	_status_anzeige = _schrift("", 12, true)
	seite.add_child(_status_anzeige)
	seite.add_child(_schrift(HINWEIS, 11, true))


## Beschriftung. Nur lange Texte (Status, Hinweis) brechen um; kurze bleiben in einer Zeile.
func _schrift(text: String, groesse: int, umbrechen := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", groesse)
	if umbrechen:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _zahlenfeld(beschriftung: String, seite: VBoxContainer) -> SpinBox:
	var zeile := HBoxContainer.new()
	zeile.add_child(_schrift(beschriftung, 14))
	var feld := SpinBox.new()
	feld.min_value = 0
	feld.step = 1
	feld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(feld)
	seite.add_child(zeile)
	return feld


func _blick_name(b: String) -> String:
	var namen: Dictionary = {"sued": "Süd", "west": "West", "nord": "Nord", "ost": "Ost"}
	return String(namen[b])


## Auswahl setzen (-1 = keine). Liste, Grundriss und Eigenschaften folgen.
func _waehle(i: int) -> void:
	_auswahl = i
	_leinwand.auswahl = i
	_liste.deselect_all()
	if i >= 0:
		_liste.select(i)
	_aktualisiere_eigenschaften()
	_leinwand.queue_redraw()


func _aktualisiere() -> void:
	_liste.clear()
	for e in _eintraege:
		var kind := str(e.kind)
		_liste.add_item("%s  (%d, %d)" % [KIND_NAMEN.get(kind, kind), e.rect[0], e.rect[1]])
	_waehle(_auswahl if _auswahl < _eintraege.size() else -1)
	_leinwand.eintraege = _eintraege
	_status_anzeige.text = _status + (" · ungespeichert" if _geaendert else "")
	_rueck_knopf.disabled = _rueckverlauf.is_empty()
	_vor_knopf.disabled = _vorverlauf.is_empty()
	_leinwand.queue_redraw()


func _aktualisiere_eigenschaften() -> void:
	var gewaehlt := _auswahl >= 0
	_x.editable = gewaehlt
	_y.editable = gewaehlt
	_blick.disabled = not gewaehlt
	if not gewaehlt:
		_art.text = "Nichts gewählt"
		_blick_zeile.visible = false
		return
	var e: Dictionary = _eintraege[_auswahl]
	var r: Array = e.rect
	_art.text = KIND_NAMEN.get(str(e.kind), str(e.kind))
	_blick_zeile.visible = RaumDaten.KINDS_MIT_BLICK.has(str(e.kind))
	_blick.select(RaumDaten.BLICKE.find(str(e.get("blick", RaumDaten.BLICK_STANDARD))))
	var breite := int(r[2]) - int(r[0])
	var hoehe := int(r[3]) - int(r[1])
	_x.max_value = _leinwand.fw() - breite
	_y.max_value = _leinwand.fh() - hoehe
	_x.set_value_no_signal(r[0])
	_y.set_value_no_signal(r[1])


## Änderung vorbereiten: bisherigen Zustand für Rückgängig merken, Wiederholen verwerfen.
func _vor_aenderung() -> void:
	_rueckverlauf.append(_eintraege.duplicate(true))
	_vorverlauf.clear()
	_geaendert = true


## Lage des Eintrags auf (x0, y0), am Grundriss begrenzt. Ohne Zug: ein Rückgängig-Schritt.
func _lage_setzen(i: int, x0: int, y0: int) -> void:
	if i < 0:
		return
	var r: Array = _eintraege[i].rect
	var breite := int(r[2]) - int(r[0])
	var hoehe := int(r[3]) - int(r[1])
	var neu := [clampi(x0, 0, _leinwand.fw() - breite), clampi(y0, 0, _leinwand.fh() - hoehe)]
	if neu[0] == int(r[0]) and neu[1] == int(r[1]):
		return
	_vor_aenderung()
	_schreibe_lage(i, neu[0], neu[1], breite, hoehe)
	_aktualisiere()


## Lage beim Ziehen mit der Maus: der erste Schritt legt den Rückgängig-Schritt an, die weiteren gehören dazu.
func _lage_setzen_zug(i: int, x0: int, y0: int) -> void:
	if i < 0:
		return
	var r: Array = _eintraege[i].rect
	var breite := int(r[2]) - int(r[0])
	var hoehe := int(r[3]) - int(r[1])
	var neu := [clampi(x0, 0, _leinwand.fw() - breite), clampi(y0, 0, _leinwand.fh() - hoehe)]
	if neu[0] == int(r[0]) and neu[1] == int(r[1]):
		return
	if not _in_zug:
		_vor_aenderung()
		_in_zug = true
	_schreibe_lage(i, neu[0], neu[1], breite, hoehe)
	_aktualisiere()


func _schreibe_lage(i: int, x0: int, y0: int, breite: int, hoehe: int) -> void:
	_eintraege[i].rect = [x0, y0, x0 + breite, y0 + hoehe]


func _lage_aus_feldern() -> void:
	if _auswahl < 0:
		return
	_lage_setzen(_auswahl, int(_x.value), int(_y.value))


func _blick_gewaehlt(index: int) -> void:
	if _auswahl < 0:
		return
	var neu: String = RaumDaten.BLICKE[index]
	if str(_eintraege[_auswahl].get("blick", RaumDaten.BLICK_STANDARD)) == neu:
		return
	_vor_aenderung()
	_eintraege[_auswahl]["blick"] = neu
	_aktualisiere()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var taste := event as InputEventKey
	if not (taste.pressed and not taste.echo):
		return
	var behandelt := true
	if taste.ctrl_pressed and taste.keycode == KEY_S:
		_speichern()
	elif taste.ctrl_pressed and taste.keycode == KEY_Z:
		_rueckgaengig()
	elif taste.ctrl_pressed and taste.keycode == KEY_Y:
		_wiederherstellen()
	elif taste.keycode == KEY_ESCAPE:
		_waehle(-1)
	elif _auswahl >= 0 and taste.keycode == KEY_R:
		_dreh_blick()
	elif _auswahl >= 0 and taste.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		_schiebe(taste.keycode)
	else:
		behandelt = false
	if behandelt:
		get_viewport().set_input_as_handled()


func _dreh_blick() -> void:
	var e: Dictionary = _eintraege[_auswahl]
	if not RaumDaten.KINDS_MIT_BLICK.has(str(e.kind)):
		return
	var neu := RaumDaten.blick_weiter(str(e.get("blick", RaumDaten.BLICK_STANDARD)))
	_blick_gewaehlt(RaumDaten.BLICKE.find(neu))


func _schiebe(taste: int) -> void:
	var r: Array = _eintraege[_auswahl].rect
	var s := RaumDaten.schritt_fuer(r)
	var richtungen: Dictionary = {KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1)}
	var richtung: Vector2i = richtungen[taste]
	_lage_setzen(_auswahl, int(r[0]) + richtung.x * s, int(r[1]) + richtung.y * s)


func _rueckgaengig() -> void:
	if _rueckverlauf.is_empty():
		return
	_vorverlauf.append(_eintraege.duplicate(true))
	_eintraege = _rueckverlauf.pop_back()
	_stand_geaendert()


func _wiederherstellen() -> void:
	if _vorverlauf.is_empty():
		return
	_rueckverlauf.append(_eintraege.duplicate(true))
	_eintraege = _vorverlauf.pop_back()
	_stand_geaendert()


## Nach Rückgängig oder Wiederholen: Auswahl prüfen und Anzeige neu aufbauen.
func _stand_geaendert() -> void:
	_geaendert = true
	_in_zug = false
	_leinwand.eintraege = _eintraege
	_aktualisiere()


func _speichern() -> void:
	var text := FileAccess.get_file_as_string(DATEI)
	if RaumDaten.eintrags_anzahl(text, ZIEL) != _eintraege.size():
		_status = "Speichern abgebrochen: Listenblock in data.gd nicht gefunden"
		_aktualisiere()
		return
	var neu := RaumDaten.schreibe_deko(text, ZIEL, _eintraege)
	var datei := FileAccess.open(DATEI, FileAccess.WRITE)
	datei.store_string(neu)
	datei.close()
	_geaendert = false
	_status = "gespeichert in data.gd · Spiel neu starten, damit die Anordnung erscheint"
	_aktualisiere()
