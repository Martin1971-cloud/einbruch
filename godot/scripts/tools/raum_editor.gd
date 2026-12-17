class_name RaumEditor
extends Control
## Raumeditor für die Einrichtung eines Ziels. Entwurfswerkzeug, nicht Teil des Spiels.
## Starten: godot --path godot res://scenes/tools/raum_editor.tscn
##
## Links der Grundriss. Ziehen verschiebt ein Stück und alles, was darauf oder darin liegt (Kasse auf dem Tisch,
## Beute im Regal). Rechts die Liste, das Eigenschaftenfeld (Blick, Lage) und Rückgängig/Wiederholen.
## Speichern (Strg+S) schreibt in gebaeude/<ziel>.json, nur wenn kein Stück an einer ungültigen Stelle steht.

const ZIEL := "kuriositaet"
const SEITE_BREITE := 300.0
const TYPEN_BREITE := 160.0
const VORSCHAU_BREITE := 180.0
const SZENE := "res://scenes/tools/raum_editor.tscn"
const SPIEL_SZENE := "res://scenes/main.tscn"
## Anzeigename einer Art (Texte.t mit Schlüssel "editor.art.<art>")
func _art_name(kind: String) -> String:
	return Texte.t("editor.art." + kind)

var _text := ""  # Dateiinhalt beim Laden, zum Erkennen fremder Änderungen
var _layout: Dictionary = {}
var _objekte: Array = []  # alles, was der Editor zeigt oder mitführt: deko, moebel, beute
var _grid: Dictionary = {}
var _rueckverlauf: Array = []  # Zustände vor jeder Änderung, für Rückgängig
var _vorverlauf: Array = []  # zurückgenommene Zustände, für Wiederholen
var _auswahl := -1  # Index in _objekte
var _sichtbar: Array = []  # Indizes der Stücke in der Liste (ohne Beute)
var _geaendert := false
var _in_zug := false  # ein Ziehen mit der Maus läuft: alle Schritte gehören zu einem Rückgängig-Schritt
var _zug_gruppe: Array = []  # [[index, rect_am_Zugbeginn], ...]: das gezogene Stück und seine Inhalte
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
var _typ := ""  # zuletzt gewählter Typ zum Einfügen
var _vorschau: TextureRect
var _einfuegen_knopf: Button
var _entfernen_knopf: Button


func _ready() -> void:
	_baue_oberflaeche()
	_lade(FileAccess.get_file_as_string(RaumDaten.pfad(ZIEL)), "%s geladen")


## Stand aus dem Text der Datei übernehmen (beim Start und nach dem Speichern).
func _lade(text: String, meldung: String) -> void:
	_text = text
	_layout = JsonLesen.new().lies(text)
	_objekte = RaumDaten.lies(_layout)
	_grid = RaumDaten.grundriss(_layout)
	_rueckverlauf.clear()
	_vorverlauf.clear()
	_auswahl = -1
	_geaendert = false
	_in_zug = false
	_status = meldung % (Texte.t("editor.stuecke") % _sichtbar_anzahl())
	_leinwand.einrichten(_grid, _objekte)
	_aktualisiere()


func _sichtbar_anzahl() -> int:
	var n := 0
	for o in _objekte:
		if o.art != "beute":
			n += 1
	return n


## Öffnet den Raumeditor von einer beliebigen Stelle des Spiels aus (nur in Debug-Versionen aufgerufen).
static func oeffnen() -> void:
	Engine.get_main_loop().change_scene_to_file(SZENE)


## Zurück zum Spiel. Der Editor hat keinen eigenen Spielstand, daher startet das Spiel beim Titel neu.
static func zurueck_ins_spiel() -> void:
	Engine.get_main_loop().change_scene_to_file(SPIEL_SZENE)


func _baue_oberflaeche() -> void:
	var haupt := HBoxContainer.new()
	haupt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(haupt)
	_leinwand = RaumLeinwand.new()
	_leinwand.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_leinwand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_leinwand.mouse_filter = Control.MOUSE_FILTER_STOP
	haupt.add_child(_leinwand)
	_leinwand.auswahl_gewaehlt.connect(_waehle)
	_leinwand.verschoben.connect(_verschieben_maus)
	_leinwand.verschieben_beendet.connect(func() -> void: _in_zug = false)

	var seite := VBoxContainer.new()
	seite.custom_minimum_size.x = SEITE_BREITE
	haupt.add_child(seite)

	seite.add_child(_schrift("Einrichtung", 16))
	_liste = ItemList.new()
	_liste.custom_minimum_size.y = 180
	_liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	seite.add_child(_liste)
	_liste.item_selected.connect(func(zeile: int) -> void: _waehle(_sichtbar[zeile]))

	seite.add_child(HSeparator.new())
	seite.add_child(_schrift("Auswahl", 16))
	_art = _schrift("", 14)
	seite.add_child(_art)

	_blick_zeile = HBoxContainer.new()
	_blick_zeile.add_child(_schrift("Blick", 14))
	_blick = OptionButton.new()
	for b in RaumDaten.BLICKE:
		_blick.add_item(Texte.t("editor.blick." + b))
	_blick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blick.item_selected.connect(func(nr: int) -> void: _blick_gewaehlt(nr))
	_blick_zeile.add_child(_blick)
	seite.add_child(_blick_zeile)

	_x = _zahlenfeld("Lage x", seite)
	_y = _zahlenfeld("Lage y", seite)
	_x.value_changed.connect(func(_v: float) -> void: _lage_aus_feldern())
	_y.value_changed.connect(func(_v: float) -> void: _lage_aus_feldern())

	seite.add_child(HSeparator.new())
	var knoepfe := HBoxContainer.new()
	_rueck_knopf = Button.new()
	_rueck_knopf.text = Texte.t("editor.rueckgaengig")
	_rueck_knopf.pressed.connect(_rueckgaengig)
	knoepfe.add_child(_rueck_knopf)
	_vor_knopf = Button.new()
	_vor_knopf.text = Texte.t("editor.wiederholen")
	_vor_knopf.pressed.connect(_wiederherstellen)
	knoepfe.add_child(_vor_knopf)
	seite.add_child(knoepfe)

	_entfernen_knopf = Button.new()
	_entfernen_knopf.text = Texte.t("editor.entfernen")
	_entfernen_knopf.pressed.connect(_entferne)
	seite.add_child(_entfernen_knopf)

	var speichern := Button.new()
	speichern.text = "Speichern (Strg+S)"
	speichern.pressed.connect(_speichern)
	seite.add_child(speichern)
	var zurueck := Button.new()
	zurueck.text = Texte.t("editor.zurueck")
	zurueck.pressed.connect(zurueck_ins_spiel)
	seite.add_child(zurueck)

	_status_anzeige = _schrift("", 12, true)
	seite.add_child(_status_anzeige)
	seite.add_child(_schrift(Texte.t("editor.hinweis"), 11, true))

	var typen := VBoxContainer.new()
	typen.custom_minimum_size.x = TYPEN_BREITE
	typen.add_child(_schrift(Texte.t("editor.einfuegen.titel"), 16))
	var vorschau := VBoxContainer.new()
	vorschau.custom_minimum_size.x = VORSCHAU_BREITE
	vorschau.add_child(_schrift(Texte.t("editor.einfuegen.vorschau"), 16))
	_vorschau = TextureRect.new()
	_vorschau.custom_minimum_size = Vector2(VORSCHAU_BREITE, VORSCHAU_BREITE)
	_vorschau.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vorschau.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vorschau.add_child(_vorschau)
	_einfuegen_knopf = Button.new()
	_einfuegen_knopf.text = Texte.t("editor.einfuegen.knopf")
	_einfuegen_knopf.disabled = true
	_einfuegen_knopf.pressed.connect(func() -> void: _fuege_ein(_typ))
	vorschau.add_child(_einfuegen_knopf)
	for code in RaumAuswahl.fuer(ZIEL):
		var knopf := Button.new()
		knopf.text = RaumDaten.MOEBEL_ARTEN[code]
		knopf.pressed.connect(_typ_gewaehlt.bind(code))
		typen.add_child(knopf)
	haupt.add_child(typen)
	haupt.add_child(vorschau)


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


## Auswahl setzen (-1 = keine). Liste, Grundriss und Eigenschaften folgen.
func _waehle(i: int) -> void:
	_auswahl = i
	_leinwand.auswahl = i
	_liste.deselect_all()
	var zeile := _sichtbar.find(i)
	if zeile >= 0:
		_liste.select(zeile)
	_aktualisiere_eigenschaften()
	_leinwand.queue_redraw()


func _aktualisiere() -> void:
	_sichtbar.clear()
	_liste.clear()
	for i in range(_objekte.size()):
		var o: Dictionary = _objekte[i]
		if o.art == "beute":
			continue
		var r: Array = o.rect
		_sichtbar.append(i)
		_liste.add_item("%s  (%d, %d)" % [_art_name(str(o.kind)), r[0], r[1]])
	_leinwand.objekte = _objekte
	_waehle(_auswahl if _auswahl < _objekte.size() else -1)
	var ungueltig := 0
	for i in range(_objekte.size()):
		if _objekte[i].art != "beute" and not RaumDaten.konflikte(_grid, _objekte, i).is_empty():
			ungueltig += 1
	_status_anzeige.text = _status + (" · ungespeichert" if _geaendert else "") + (
		Texte.t("editor.status.ungueltig") % ungueltig if ungueltig > 0 else "")
	_rueck_knopf.disabled = _rueckverlauf.is_empty()
	_vor_knopf.disabled = _vorverlauf.is_empty()
	_leinwand.queue_redraw()


func _aktualisiere_eigenschaften() -> void:
	var gewaehlt := _auswahl >= 0
	_entfernen_knopf.disabled = not gewaehlt or _objekte[_auswahl].art == "beute"
	_x.editable = gewaehlt
	_y.editable = gewaehlt
	_blick.disabled = not gewaehlt
	if not gewaehlt:
		_art.text = Texte.t("editor.nichts_gewaehlt")
		_blick_zeile.visible = false
		return
	var o: Dictionary = _objekte[_auswahl]
	var r: Array = o.rect
	_art.text = _art_name(str(o.kind))
	_blick_zeile.visible = o.art == "deko" and RaumDaten.KINDS_MIT_BLICK.has(str(o.kind))
	_blick.select(RaumDaten.BLICKE.find(str(o.get("blick", RaumDaten.BLICK_STANDARD))))
	_x.max_value = _leinwand.fw() - (int(r[2]) - int(r[0]))
	_y.max_value = _leinwand.fh() - (int(r[3]) - int(r[1]))
	_x.set_value_no_signal(r[0])
	_y.set_value_no_signal(r[1])


## Zeigt Vorschau und Einfügen für einen Typ.
func _typ_gewaehlt(code: String) -> void:
	_typ = code
	_vorschau.texture = RaumAuswahl.bild(code)
	_einfuegen_knopf.disabled = false


## Entfernt das gewählte Stück aus dem Grundriss. Beute bleibt, sie gehört zum Ziel.
func _entferne() -> void:
	if _auswahl < 0 or _objekte[_auswahl].art == "beute":
		return
	_vor_aenderung()
	_objekte.remove_at(_auswahl)
	_leinwand.einrichten(_grid, _objekte)
	_waehle(-1)
	_aktualisiere()


## Fügt ein Möbel des Typs code an der ersten Stelle ein, an der es ohne Konflikt passt.
func _fuege_ein(code: String) -> void:
	var vorher := _objekte.duplicate(true)
	var g := RaumAuswahl.groesse(code)
	var sub := Sim.SUB
	for fy in range(int(_grid.h) / sub):
		for fx in range(int(_grid.w) / sub):
			var r := [fx * sub, fy * sub, (fx + g.x) * sub, (fy + g.y) * sub]
			_objekte.append({"art": "moebel", "kind": RaumDaten.MOEBEL_ARTEN[code], "code": code, "index": -1, "rect": r, "orig": r.duplicate()})
			if RaumDaten.konflikte(_grid, _objekte, _objekte.size() - 1).is_empty():
				_rueckverlauf.append(vorher)
				_vorverlauf.clear()
				_geaendert = true
				_leinwand.einrichten(_grid, _objekte)
				_aktualisiere()
				_waehle(_objekte.size() - 1)
				return
			_objekte.pop_back()
	_status = Texte.t("editor.einfuegen.kein_platz")
	_aktualisiere()


## Änderung vorbereiten: bisherigen Zustand für Rückgängig merken, Wiederholen verwerfen.
func _vor_aenderung() -> void:
	_rueckverlauf.append(_objekte.duplicate(true))
	_vorverlauf.clear()
	_geaendert = true


## Stück und alles, was in seiner Lage liegt, mit ihren Lagen am Beginn des Zugs.
func _gruppe(i: int) -> Array:
	var rahmen: Array = _objekte[i].rect
	var gruppe := [[i, (rahmen as Array).duplicate()]]
	for k in range(_objekte.size()):
		if k != i and RaumDaten.innen(_objekte[k].rect, rahmen):
			gruppe.append([k, (_objekte[k].rect as Array).duplicate()])
	return gruppe


## Gruppe um d verschieben. d wird so begrenzt, dass das gezogene Stück im Grundriss bleibt.
func _verschiebe_gruppe(gruppe: Array, d: Vector2i) -> void:
	var start: Array = gruppe[0][1]
	var breite := int(start[2]) - int(start[0])
	var hoehe := int(start[3]) - int(start[1])
	var dx := clampi(d.x, -int(start[0]), _leinwand.fw() - breite - int(start[0]))
	var dy := clampi(d.y, -int(start[1]), _leinwand.fh() - hoehe - int(start[1]))
	for eintrag in gruppe:
		var r: Array = eintrag[1]
		_objekte[eintrag[0]].rect = [int(r[0]) + dx, int(r[1]) + dy, int(r[2]) + dx, int(r[3]) + dy]
	_geaendert = true


## Verschieben mit der Maus. Der erste Schritt legt den Rückgängig-Schritt an, die weiteren gehören dazu.
func _verschieben_maus(i: int, x0: int, y0: int) -> void:
	if i < 0:
		return
	if not _in_zug:
		_vor_aenderung()
		_in_zug = true
		_zug_gruppe = _gruppe(i)
	var start: Array = _zug_gruppe[0][1]
	_verschiebe_gruppe(_zug_gruppe, Vector2i(x0 - int(start[0]), y0 - int(start[1])))
	_aktualisiere()


## Lage des Stücks auf (x0, y0) setzen, mit allem, was darin liegt. Ein Rückgängig-Schritt.
func _lage_setzen(i: int, x0: int, y0: int) -> void:
	if i < 0:
		return
	var r: Array = _objekte[i].rect
	var d := Vector2i(x0 - int(r[0]), y0 - int(r[1]))
	if d == Vector2i.ZERO:
		return
	_vor_aenderung()
	_verschiebe_gruppe(_gruppe(i), d)
	_aktualisiere()


func _lage_aus_feldern() -> void:
	if _auswahl < 0:
		return
	_lage_setzen(_auswahl, int(_x.value), int(_y.value))


func _blick_gewaehlt(nr: int) -> void:
	if _auswahl < 0 or _objekte[_auswahl].art != "deko":
		return
	var neu: String = RaumDaten.BLICKE[nr]
	if str(_objekte[_auswahl].get("blick", RaumDaten.BLICK_STANDARD)) == neu:
		return
	_vor_aenderung()
	_objekte[_auswahl]["blick"] = neu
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
	var o: Dictionary = _objekte[_auswahl]
	if o.art != "deko" or not RaumDaten.KINDS_MIT_BLICK.has(str(o.kind)):
		return
	var neu := RaumDaten.blick_weiter(str(o.get("blick", RaumDaten.BLICK_STANDARD)))
	_blick_gewaehlt(RaumDaten.BLICKE.find(neu))


func _schiebe(taste: int) -> void:
	var r: Array = _objekte[_auswahl].rect
	var s := RaumDaten.schritt_fuer(str(_objekte[_auswahl].kind))
	var richtungen: Dictionary = {KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1)}
	var richtung: Vector2i = richtungen[taste]
	_lage_setzen(_auswahl, int(r[0]) + richtung.x * s, int(r[1]) + richtung.y * s)


func _rueckgaengig() -> void:
	if _rueckverlauf.is_empty():
		return
	_vorverlauf.append(_objekte.duplicate(true))
	_objekte = _rueckverlauf.pop_back()
	_stand_geaendert()


func _wiederherstellen() -> void:
	if _vorverlauf.is_empty():
		return
	_rueckverlauf.append(_objekte.duplicate(true))
	_objekte = _vorverlauf.pop_back()
	_stand_geaendert()


## Nach Rückgängig oder Wiederholen: Zug beenden, Anzeige neu aufbauen.
func _stand_geaendert() -> void:
	_geaendert = true
	_in_zug = false
	_aktualisiere()


func _speichern() -> void:
	var ungueltig := 0
	for i in range(_objekte.size()):
		if _objekte[i].art != "beute" and not RaumDaten.konflikte(_grid, _objekte, i).is_empty():
			ungueltig += 1
	if ungueltig > 0:
		_status = Texte.t("editor.speichern.ungueltig") % ungueltig
		_aktualisiere()
		return
	var pfad := RaumDaten.pfad(ZIEL)
	if FileAccess.get_file_as_string(pfad) != _text:
		_status = Texte.t("editor.speichern.geaendert")
		_aktualisiere()
		return
	var neu := JSON.stringify(RaumDaten.schreibe(_layout, _objekte), "  ")
	var ziel_pfad := RaumDaten.speicher_pfad(ZIEL, OS.has_feature("editor"))
	var datei := FileAccess.open(ziel_pfad, FileAccess.WRITE)
	datei.store_string(neu)
	datei.close()
	_lade(neu, Texte.t("editor.speichern.gespeichert") % [ProjectSettings.globalize_path(ziel_pfad), "%s"])
