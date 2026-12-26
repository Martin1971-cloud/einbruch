extends Control
## Gebäude-Editor: Eigenständige Szene, die dieselben Gebäudedateien wie das Spiel bearbeitet.
## Starten: godot --path godot res://scenes/editor/gebaeude_editor.tscn
## Bedienung: Ein Klick auf ein Feld wählt es aus und zeigt, was dort liegt. Rechtsklick öffnet das Menü mit den
## Aktionen für dieses Feld. Nicht mögliche Aktionen sind ausgegraut, mit Grund.
## Tasten: 1 bis 5 wählen das Werkzeug, Entf entfernt, Strg+S speichert, Strg+Z nimmt zurück, Strg+Y wiederholt,
## Strg+0 setzt den Zoom zurück, Esc hebt Werkzeug und Auswahl auf.
## Jede Änderung wird vor dem Ausführen geprüft (docs/RAUMREGELN.md, Abschnitt 7a).

const AUSWAHL := "auswahl"
const OHNE_FELD := Vector2i(-1, -1)
## Alle Zeichen der Karte, in der Reihenfolge der Legende: Umgebung, Bauteile, Bedienstellen, Einrichtung.
const MENU_BILD_BREITE := 24
const VORSCHAU_BREITE := 200
const MENU_BREITE := 340
const MENU_HOEHE := 560
const FLAECHEN_BREITE := 256
const FLAECHEN_KACHEL := Vector2(124, 124)
const FLAECHEN_RAHMEN := Color(1.0, 0.82, 0.2)  # Rand der gewählten Kachel
const LEGENDE_ZEICHEN := [".", "o", "W", "D", "F", "T", "H", "K", "C", "S"]
const FARBE_SPERRE := Color(0.95, 0.25, 0.25)

var _auswahl: OptionButton
var _ansicht: GrundrissAnsicht
var _meldung: Label
var _info: Label
var _aktionsleiste: HFlowContainer
var _zid := ""
var _daten := {}
var _etage := 0
var _rand: Array[SpinBox] = []
var _verlauf := EditorVerlauf.new()
var _sicherung: EditorSicherung
var _werkzeuge: EditorWerkzeuge
var _zuletzt := EditorZuletzt.new()
var _offen := {}  # aufgeklappte Menügruppen (Weg -> true), bleibt beim nächsten Feld
var _strich := 0  # Nummer des Strichs: alle Felder eines Strichs sind ein Schritt im Verlauf
var _treppe_start := Vector2i(-1, -1)
var _beute_wert: SpinBox
var _aktion_knopf: Button
var _aktion_menue: PopupPanel
var _menue_liste: VBoxContainer
var _vorschau_bild: TextureRect
var _vorschau_name: Label
## Alle Aktionen des markierten Feldes als Blätter, in der Reihenfolge des Menüs. Die Nummer im Menü ist der Index hier.
var _aktion_liste: Array = []
var _markiert := OHNE_FELD
var _neu_dialog: AcceptDialog
var _grund_dialog: AcceptDialog
var _flaechen: Dictionary = {}  # Rolle -> ButtonGroup der Kachel-Galerie
var _legende: HFlowContainer
var _flaechen_kopf: Button
var _befunde: EditorBefunde
var _befunde_veraltet := false  # nach einer Änderung einmal neu prüfen, nicht je gemaltem Feld
var _neu_id: LineEdit
var _neu_breite: SpinBox
var _neu_hoehe: SpinBox
var _neu_etagen: SpinBox
var _neu_fehler: Label
var _etagen_knoepfe: HBoxContainer
var _wurzel: VBoxContainer
var _groesse_info: Label


func _ready() -> void:
	get_tree().auto_accept_quit = false  # beim Schließen erst nach ungespeicherten Änderungen fragen
	_sicherung = EditorSicherung.new()
	_sicherung.speichern = _speichern
	_sicherung.behalten = func() -> void: _waehle_eintrag(_auswahl, _zid)
	add_child(_sicherung)
	_baue_kopfleiste()
	var spalte := VBoxContainer.new()
	spalte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wurzel.add_child(spalte)
	_baue_aktionsleiste(spalte)
	_baue_mitte(spalte)
	# Beim Start steht die Überschrift in der Auswahl, angezeigt wird trotzdem das erste Gebäude.
	if _auswahl.item_count > 1:
		_lade(_auswahl.get_item_metadata(1))

func _exit_tree() -> void:
	get_tree().auto_accept_quit = true


func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST:
		_sicherung.frage(_daten, get_tree().quit)


## Ein Stern hinter dem Gebäude zeigt: Hier gibt es Änderungen, die noch nicht gespeichert sind.
func _zeige_stand() -> void:
	# Die Prüfung dauert spürbar: beim Malen erst am Ende des Strichs
	if _befunde.visible and not _befunde_veraltet and not _ansicht.malt_gerade():
		_befunde_veraltet = true
		_aktualisiere_befunde.call_deferred()
	for i in _auswahl.item_count:
		if _auswahl.get_item_metadata(i) == _zid:
			_auswahl.set_item_text(i, "%s *" % _name(_zid) if _sicherung.geaendert(_daten) else _name(_zid))


# Kopfzeile: Gebäudeauswahl, Datei, Bearbeiten (Rückgängig, Wiederholen), Ansicht (Etagen, Prüfen)
func _baue_kopfleiste() -> void:
	_wurzel = VBoxContainer.new()
	_wurzel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_wurzel)
	var kopf := HBoxContainer.new()
	_wurzel.add_child(kopf)
	# Drei Gruppen: Datei (Speichern, Neu), Bearbeiten (Rückgängig, Wiederholen), Ansicht (Etagen, Prüfen)
	_baue_neu_dialog()
	_baue_grund_dialog()
	kopf.add_child(VSeparator.new())
	kopf.add_child(_baue_menue("editor.menue_datei", [["editor.neu", func() -> void: _sicherung.frage(_daten, _neu_oeffnen), "editor.tipp_neu"], ["editor.speichern", _speichern, "editor.tipp_speichern"]]))
	kopf.add_child(_baue_menue("editor.menue_bearbeiten", [["editor.rueckgaengig", _rueckgaengig, "editor.tipp_rueckgaengig"], ["editor.wiederholen", _wiederholen, "editor.tipp_wiederholen"], ["editor.grundflaeche_oeffnen", _grundflaeche_oeffnen, "editor.tipp_grundflaeche"]]))
	kopf.add_child(_baue_menue("editor.menue_ansicht", [["editor.zoom_gross", _zoome.bind(GrundrissAnsicht.ZOOM_SCHRITT), "editor.tipp_zoom"],
		["editor.zoom_klein", _zoome.bind(1.0 / GrundrissAnsicht.ZOOM_SCHRITT), "editor.tipp_zoom"],
		["editor.zoom_normal", func() -> void: _ansicht.setze_zoom(1.0), "editor.tipp_zoom_normal"]]))
	kopf.add_child(VSeparator.new())
	_etagen_knoepfe = HBoxContainer.new()
	kopf.add_child(_etagen_knoepfe)
	var pruefen := Button.new()
	pruefen.text = Texte.t("editor.pruefen")
	pruefen.pressed.connect(_pruefen)
	pruefen.tooltip_text = Texte.t("editor.tipp_pruefen")
	kopf.add_child(pruefen)
	# Das Gebäude ganz rechts und farbig: es bestimmt, woran alle anderen Menüs arbeiten
	kopf.add_child(VSeparator.new())
	_auswahl = OptionButton.new()
	_auswahl.tooltip_text = Texte.t("editor.tipp_gebaeude")
	_auswahl.modulate = Color(1.0, 0.85, 0.45)
	_fuelle_auswahl()
	_auswahl.item_selected.connect(func(i: int): _sicherung.frage(_daten, _lade.bind(_auswahl.get_item_metadata(i))))
	kopf.add_child(_auswahl)

func _zoome(faktor: float) -> void:
	_ansicht.setze_zoom(_ansicht.zoom * faktor)


## Ein Menü der Kopfleiste. Die Einträge sind Befehle, der Titel nennt die Gruppe. Jeder Eintrag: Textschlüssel, Befehl, Tipp.
func _baue_menue(titel: String, eintraege: Array) -> MenuButton:
	var menue := MenuButton.new()
	menue.text = Texte.t(titel)
	var liste := menue.get_popup()
	for nr in eintraege.size():
		liste.add_item(Texte.t(eintraege[nr][0]), nr)
		liste.set_item_tooltip(nr, Texte.t(eintraege[nr][2]))
	liste.id_pressed.connect(func(nr: int) -> void: eintraege[nr][1].call())
	return menue


# Aktionsleiste: Aktion wählen, Beutewert, Meldung. Das Aktionsmenü ist ein Popup daneben.
func _baue_aktionsleiste(spalte: VBoxContainer) -> void:
	_meldung = Label.new()
	_info = Label.new()
	_aktionsleiste = HFlowContainer.new()
	spalte.add_child(_aktionsleiste)
	_werkzeuge = EditorWerkzeuge.new()
	_werkzeuge.gewechselt.connect(func(id: String) -> void: _ansicht.malen = id != "auswahl")
	_aktionsleiste.add_child(_werkzeuge)
	_aktionsleiste.add_child(VSeparator.new())
	_aktionsleiste.add_child(_info)
	_aktion_knopf = Button.new()
	_aktion_knopf.text = Texte.t("editor.aktion_waehlen")
	_aktion_knopf.tooltip_text = Texte.t("editor.tipp_aktion")
	_aktion_knopf.pressed.connect(_aktion_oeffnen)
	_aktionsleiste.add_child(_aktion_knopf)
	_baue_aktionsmenue()
	_beute_wert = SpinBox.new()
	_beute_wert.max_value = 100000000
	_beute_wert.step = 1
	_beute_wert.custom_arrow_step = 100
	_beute_wert.value = 1000
	_beute_wert.tooltip_text = Texte.t("editor.tipp_beute_wert")
	_beute_wert.value_changed.connect(_wert_geaendert)
	# Ein getippter Wert zählt auch ohne Eingabetaste, sobald man woanders hinklickt
	_beute_wert.get_line_edit().focus_exited.connect(_beute_wert.apply)
	var wert_etikett := Label.new()
	wert_etikett.text = Texte.t("editor.beute_wert_label")
	_aktionsleiste.add_child(wert_etikett)
	_aktionsleiste.add_child(_beute_wert)
	_aktionsleiste.add_child(_meldung)

# Popup mit der Liste der Aktionen links und der Vorschau rechts.
func _baue_aktionsmenue() -> void:
	_aktion_menue = PopupPanel.new()
	var grund := StyleBoxFlat.new()  # deckend, damit die Legende dahinter nicht durchscheint
	grund.bg_color = Color(0.11, 0.12, 0.15)
	grund.set_border_width_all(1)
	grund.border_color = Color(0.89, 0.71, 0.35)
	grund.set_content_margin_all(8)
	_aktion_menue.add_theme_stylebox_override("panel", grund)
	var zeile := HBoxContainer.new()
	_aktion_menue.add_child(zeile)
	var rollbar := ScrollContainer.new()
	rollbar.custom_minimum_size = Vector2(MENU_BREITE, MENU_HOEHE)
	zeile.add_child(rollbar)
	_menue_liste = VBoxContainer.new()
	_menue_liste.custom_minimum_size = Vector2(MENU_BREITE, 0)
	rollbar.add_child(_menue_liste)
	var vorschau := VBoxContainer.new()
	vorschau.custom_minimum_size = Vector2(VORSCHAU_BREITE, 0)
	zeile.add_child(vorschau)
	_vorschau_bild = TextureRect.new()
	_vorschau_bild.custom_minimum_size = Vector2(VORSCHAU_BREITE, VORSCHAU_BREITE)
	_vorschau_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vorschau_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vorschau.add_child(_vorschau_bild)
	_vorschau_name = Label.new()
	_vorschau_name.autowrap_mode = TextServer.AUTOWRAP_WORD
	vorschau.add_child(_vorschau_name)
	add_child(_aktion_menue)

# Mitte: Flächenrahmen links, Grundrissansicht in der Mitte, Legende darunter.
func _baue_mitte(spalte: VBoxContainer) -> void:
	var mitte := HBoxContainer.new()
	mitte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spalte.add_child(mitte)
	mitte.add_child(_baue_flaechen_rahmen())
	# Rollbereich, damit ein großer Grundriss nicht über den Rand hinausragt; kleiner Grundriss bleibt zentriert
	var rollen := ScrollContainer.new()
	rollen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mitte.add_child(rollen)
	var zentrum := CenterContainer.new()
	zentrum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zentrum.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollen.add_child(zentrum)
	_ansicht = GrundrissAnsicht.new()
	_ansicht.feld_geklickt.connect(_waehle)
	_ansicht.feld_rechtsgeklickt.connect(_rechtsklick)
	_ansicht.feld_verschoben.connect(_verschieben_gewaehlt)
	_ansicht.strich_begonnen.connect(func() -> void: _strich += 1)
	_ansicht.feld_gemalt.connect(_male)
	_ansicht.strich_beendet.connect(func() -> void:
		_waehle(_markiert)
		_zeige_stand())
	_ansicht.beschreibe = _beschreibe_feld
	_ansicht.focus_mode = Control.FOCUS_CLICK  # ein Klick beendet die Eingabe im Wertfeld, bevor das Feld wechselt
	zentrum.add_child(_ansicht)
	_befunde = EditorBefunde.new()
	_befunde.feld_gewaehlt.connect(_springe_zu)
	mitte.add_child(_befunde)
	_baue_legende()

## Alle Gebäudedateien. Fehlt der Ordner neben der EXE, gelten die mitgelieferten Dateien.
## Die Auswahl beginnt mit einer Überschrift, die nicht gewählt werden kann. So zeigt sie nichts vor.
func _fuelle_auswahl() -> void:
	_auswahl.clear()
	_auswahl.add_item(Texte.t("editor.kopf_gebaeude"))
	_auswahl.set_item_disabled(0, true)
	for zid in _gebaeude_ids():
		_auswahl.add_item(_name(zid))
		_auswahl.set_item_metadata(_auswahl.item_count - 1, zid)
	_auswahl.select(0)


## Wählt den Eintrag mit diesem Wert, zum Beispiel ein Werkzeug oder ein Gebäude.
func _waehle_eintrag(auswahl: OptionButton, wert: Variant) -> void:
	for i in auswahl.item_count:
		if auswahl.get_item_metadata(i) == wert:
			auswahl.select(i)


func _baue_neu_dialog() -> void:
	_neu_dialog = AcceptDialog.new()
	_neu_dialog.title = Texte.t("editor.neu_titel")
	_neu_dialog.confirmed.connect(_neu_bestaetigt)
	_neu_dialog.dialog_hide_on_ok = false
	add_child(_neu_dialog)
	var zeilen := VBoxContainer.new()
	_neu_dialog.add_child(zeilen)
	_neu_id = LineEdit.new()
	_neu_id.placeholder_text = Texte.t("editor.neu_id")
	_neu_id.text_submitted.connect(func(_text: String): _neu_bestaetigt())
	zeilen.add_child(_neu_id)
	_neu_fehler = Label.new()
	_neu_fehler.add_theme_color_override("font_color", FARBE_SPERRE)
	zeilen.add_child(_neu_fehler)
	_neu_breite = _zahlfeld(zeilen, Texte.t("editor.neu_breite"), 12)
	_neu_hoehe = _zahlfeld(zeilen, Texte.t("editor.neu_hoehe"), 10)
	_neu_etagen = _zahlfeld(zeilen, Texte.t("editor.neu_etagen"), 1)
	_neu_etagen.max_value = GebaeudeDatei.ETAGEN_NAMEN.size()


## Legende dauerhaft unten im Fenster: je Zeichen Farbfeld, Zeichen und Bedeutung, alphabetisch nach Bedeutung.
func _baue_legende() -> void:
	_legende = HFlowContainer.new()
	_wurzel.add_child(UI.fold(Texte.t("editor.legende"), _legende, false))
	var zeichen := LEGENDE_ZEICHEN + GebaeudeMoebel.CODES
	zeichen.sort_custom(func(a: String, b: String): return _feldart(a).nocasecmp_to(_feldart(b)) < 0)
	for z in zeichen:
		_legende_eintrag(GrundrissAnsicht.FARBEN.get(z, GrundrissAnsicht.MOEBEL_FARBE), _feldart(z), z)
	_legende_eintrag(GrundrissAnsicht.PUNKT_FARBE, Texte.t("editor.legende_punkt"))
	_legende_eintrag(GrundrissAnsicht.BEUTE_FARBE, Texte.t("editor.legende_beute"))
	_legende_eintrag(GrundrissAnsicht.PFEIL_FARBE, Texte.t("editor.legende_blick"))


## Ein Eintrag der Legende: Bild oder Farbfeld und die Bedeutung.
func _legende_eintrag(farbe: Color, text: String, zeichen := "") -> void:
	var eintrag := HBoxContainer.new()
	eintrag.add_child(EditorBilder.legende(zeichen, farbe))
	var erklaerung := Label.new()
	erklaerung.text = " %s   " % text
	eintrag.add_child(erklaerung)
	_legende.add_child(eintrag)


## Felder mit Beute, für den Marker im Grundriss.
func _beute_felder() -> Array:
	return _daten.get("loot", []).map(func(l: Dictionary) -> Vector2i: return Sim._v2i(l.pos))


func _zahlfeld(eltern: Node, beschriftung: String, wert: int) -> SpinBox:
	var zeile := HBoxContainer.new()
	var etikett := Label.new()
	etikett.text = beschriftung
	zeile.add_child(etikett)
	var feld := SpinBox.new()
	feld.min_value = 1
	feld.max_value = 60
	feld.value = wert
	zeile.add_child(feld)
	eltern.add_child(zeile)
	return feld


func _neu_oeffnen() -> void:
	_neu_id.text = ""
	_neu_fehler.text = ""
	_neu_dialog.popup_centered()


## Legt eine leere Gebäudedatei im Gebäudeordner an und öffnet sie. Bei einem Fehler bleibt der Dialog offen
## und zeigt den Grund; bei Erfolg schließt er sich.
func _neu_bestaetigt() -> void:
	var zid := _neu_id.text.strip_edges()
	if not GebaeudeDatei.id_gueltig(zid):
		_neu_fehler.text = Texte.t("editor.neu_id_ungueltig")
		return
	if zid in _gebaeude_ids():
		_neu_fehler.text = Texte.t("editor.neu_vorhanden") % zid
		return
	DirAccess.make_dir_recursive_absolute(GebaeudeDatei.ordner())
	var leer := GebaeudeDatei.leer(int(_neu_breite.value), int(_neu_hoehe.value), int(_neu_etagen.value))
	if not GebaeudeDatei.speichere(GebaeudeDatei.ordner().path_join("%s.json" % zid), leer):
		_neu_fehler.text = Texte.t("editor.speichern_fehlschlag")
		return
	_neu_dialog.hide()
	_fuelle_auswahl()
	_lade(zid)
	_meldung.text = Texte.t("editor.neu_angelegt") % _name(zid)


## Der Name eines Gebäudes wie im Spiel. Ein neues Gebäude ohne Namenstext zeigt seine Kennung.
func _name(zid: String) -> String:
	var schluessel := "ziel.%s.name" % zid
	var name := Texte.t(schluessel)
	return zid if name == schluessel else name


func _gebaeude_ids() -> Array:
	var ordner := GebaeudeDatei.ordner() if DirAccess.dir_exists_absolute(GebaeudeDatei.ordner()) else "res://gebaeude"
	var ids := []
	for name in DirAccess.get_files_at(ordner):
		if name.ends_with(".json"):
			ids.append(name.get_basename())
	ids.sort()
	return ids


## Die Datei eines Gebäudes: die Kopie neben der EXE, wenn es sie gibt, sonst die mitgelieferte.
func _pfad(zid: String) -> String:
	var kopie := GebaeudeDatei.ordner().path_join("%s.json" % zid)
	return kopie if FileAccess.file_exists(kopie) else GameData.layout_pfad(zid)


func _lade(zid: String) -> void:
	_zid = zid
	_waehle_eintrag(_auswahl, zid)
	_verlauf.leeren()
	_treppe_start = Vector2i(-1, -1)
	_daten = GebaeudeDatei.lade(_pfad(zid))
	_sicherung.merke(_daten)
	_zeige_stand()
	_waehle(OHNE_FELD)
	_baue_etagen_knoepfe()
	_zeige_etage(0)
	_zeige_flaechen()
	_aktualisiere_groesse()
	_meldung.text = Texte.t("editor.geladen") % _name(zid)


## Ein Knopf je Etage des Gebäudes; ohne "floors" gibt es nur einen Knopf für die ganze Karte.
func _baue_etagen_knoepfe() -> void:
	for kind in _etagen_knoepfe.get_children():
		_etagen_knoepfe.remove_child(kind)
		kind.queue_free()
	var etagen: Array = _daten.get("floors", [])
	for nr in maxi(etagen.size(), 1):
		var knopf := Button.new()
		knopf.text = etagen[nr].name if nr < etagen.size() else "EG"
		knopf.pressed.connect(func(): _zeige_etage(nr))
		_etagen_knoepfe.add_child(knopf)


## Zeigt eine Etage. Ohne Angabe "floors" ist die ganze Karte ein Stockwerk (EG). Eine fehlende Etage leert die Ansicht,
## damit kein Grundriss des vorherigen Gebäudes stehen bleibt.
func _zeige_etage(nr: int) -> void:
	_etage = nr
	var etagen: Array = _daten.get("floors", [])
	var karte: Array = _daten.get("map", [])
	if nr >= maxi(etagen.size(), 1):
		_ansicht.zeilen = []
		_ansicht.passe_groesse_an()
		return
	_ansicht.zeilen = karte
	_ansicht.punkte = _daten.get("points", {})
	_ansicht.beute_felder = _beute_felder()
	Sim.plan_cache_leeren()
	_ansicht.blick_objekte = _blick_objekte()
	var moebelbilder := EditorBilder.im_grundriss(karte, _ansicht.blick_objekte.filter(func(o): return o.has("code")))
	_ansicht.bilder = moebelbilder + EditorBilder.beute(_daten, moebelbilder.map(func(b): return b.feld))
	_ansicht.von = 0
	_ansicht.bis = karte.size()
	if not etagen.is_empty():
		_ansicht.von = int(etagen[nr].rows[0])
		_ansicht.bis = int(etagen[nr].rows[1])
	_ansicht.passe_groesse_an()


## Die Aktionen des markierten Feldes als Menü. Gruppen werden zu Untermenüs, nicht mögliche Aktionen sind ausgegraut.
func _zeige_aktionen(feld: Vector2i) -> void:
	_aktion_liste = []
	for alt in _menue_liste.get_children():
		_menue_liste.remove_child(alt)
		alt.queue_free()
	_vorschau_leeren()
	if feld != OHNE_FELD:
		var baum := _aktionen(feld)
		_baue_liste(_menue_liste, _zuletzt.gruppe(baum) + baum, 0)
	_aktion_knopf.disabled = feld == OHNE_FELD


## Baut die Liste aus dem Baum. Gruppen klappen auf und zu, Aktionen sind Schaltflächen mit Bild.
## Jede Aktion bekommt als Nummer ihren Index in _aktion_liste. Gesperrte Aktionen bleiben sichtbar (abgeblendet),
## damit man sie mit der Vorschau trotzdem sehen kann.
func _baue_liste(box: VBoxContainer, knoten: Array, tiefe: int, weg := "") -> void:
	for i in knoten.size():
		var k: Dictionary = knoten[i]
		if k.has("kinder"):
			if tiefe == 0 and i > 0:
				box.add_child(HSeparator.new())
			var kopf := Button.new()
			kopf.toggle_mode = true
			kopf.flat = true
			kopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
			kopf.text = k.name
			var pfad: String = "%s/%s" % [weg, k.name]
			var offen: bool = _offen.get(pfad, k.get("offen", false))
			kopf.button_pressed = offen
			kopf.icon = UI.pfeil("unten" if offen else "rechts")
			var kinder := VBoxContainer.new()
			var einzug := MarginContainer.new()
			einzug.add_theme_constant_override("margin_left", 16)
			einzug.add_child(kinder)
			kinder.visible = offen
			kopf.toggled.connect(_gruppe_umschalten.bind(kopf, kinder, pfad))
			box.add_child(kopf)
			box.add_child(einzug)
			_baue_liste(kinder, k.kinder, tiefe + 1, pfad)
		else:
			_aktion_liste.append(k)
			var nr := _aktion_liste.size() - 1
			var zeile := HBoxContainer.new()
			var bild := TextureRect.new()
			bild.texture = _bild(k.bild)
			bild.custom_minimum_size = Vector2(MENU_BILD_BREITE, MENU_BILD_BREITE)
			bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var knopf := Button.new()
			knopf.flat = true
			knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
			knopf.text = k.name
			knopf.tooltip_text = k.grund if k.sperre else k.hinweis
			knopf.modulate = Color(1, 1, 1, 0.45) if k.sperre else Color.WHITE
			knopf.pressed.connect(_aktion_gewaehlt_aus_liste.bind(nr))
			knopf.mouse_entered.connect(_zeige_vorschau.bind(k))
			knopf.mouse_exited.connect(_vorschau_leeren)
			zeile.add_child(bild)
			zeile.add_child(knopf)
			box.add_child(zeile)


func _gruppe_umschalten(an: bool, kopf: Button, kinder: VBoxContainer, pfad: String) -> void:
	_offen[pfad] = an
	kinder.visible = an
	kopf.icon = UI.pfeil("unten" if an else "rechts")


## Eine Aktion aus der Liste: das Menü schließt sich, gesperrte Aktionen tun nichts.
func _aktion_gewaehlt_aus_liste(nr: int) -> void:
	if _aktion_liste[nr].sperre:
		return
	_aktion_menue.hide()
	_aktion_gewaehlt(nr)


## Vorschau: das Bild der Aktion groß neben der Liste, mit Namen. Ohne Bild nur der Name.
func _zeige_vorschau(a: Dictionary) -> void:
	_vorschau_bild.texture = load(a.bild) if a.bild != "" and ResourceLoader.exists(a.bild) else null
	_vorschau_name.text = a.name


func _vorschau_leeren() -> void:
	_vorschau_bild.texture = null
	_vorschau_name.text = ""


## Bild eines Menüeintrags. Fehlt die Datei, bleibt ein neutraler Platzhalter, damit die Namen untereinander stehen.
func _bild(pfad: String) -> Texture2D:
	if ResourceLoader.exists(pfad):
		return load(pfad)
	var platz := PlaceholderTexture2D.new()
	platz.size = Vector2(MENU_BILD_BREITE, MENU_BILD_BREITE)
	return platz


## Bildpfad je Aktion: Möbel und Beute aus ihren Daten, Türen und Fenster aus der Draufsicht.
func _bild_fuer(feld: Vector2i, kind: String, param: String) -> String:
	match kind:
		"moebel":
			return GameData.MOEBEL_BILD.get(GameData.MOEBEL_TYP_FUER_CODE[param], {}).get("sued", "")
		"beute_setzen":
			var it: Dictionary = GameData.ITEMS.get(param, {})
			if it.get("icon", "") != "":
				return "res://assets/icons/loot/%s.png" % it.icon
			if it.kat == "deko":
				return GameData.DEKO_BILD.get(it.unter, GameData.MOEBEL_BILD.get(it.unter, {}).get("sued", ""))
			return ""
		"zeichen":
			# Löschen zeigt das Bauteil, das dort steht.
			var zeichen := _zeichen_bei(feld) if param == "." else param
			return {"D": "res://assets/objekte/zustand/2d/tuer_zu.png", "F": "res://assets/objekte/zustand/2d/fenster_intakt.png", "W": GameData.WAND_BILD}.get(zeichen, "")
		"eingang_setzen", "eingang":
			return "res://assets/objekte/zustand/2d/tuer_zu.png"
		"tuer_material":
			return "res://assets/objekte/zustand/2d/stahltuer_zu.png" if param == "stahl" else "res://assets/objekte/zustand/2d/tuer_zu.png"
		"fenster_sicher", "schalter":
			return "res://assets/objekte/zustand/2d/fenster_intakt.png"
		"fluchtwagen":
			return "res://assets/icons/car.png"
		"treppe_start", "treppe_entfernen":
			return _treppen_bild()
		"treppe_ende":
			return GameData.TREPPE_ABWAERTS if _treppen_bild() == GameData.TREPPE_AUFWAERTS else GameData.TREPPE_AUFWAERTS
		"beute_entfernen", "beute_wert":
			return _bild_fuer(feld, "beute_setzen", GebaeudeBeute.eintrag_bei(_daten, feld).get("id", ""))
		"moebel_drehen", "moebel_entfernen":
			return GameData.MOEBEL_BILD.get(GameData.MOEBEL_TYP_FUER_CODE[_zeichen_bei(feld)], {}).get("sued", "")
	return ""


## Die Treppe zeigt vom Start aus: auf dem obersten Stockwerk nach unten, sonst nach oben.
func _treppen_bild() -> String:
	var stockwerke: int = _daten.get("floors", []).size()
	if stockwerke > 1 and _etage == stockwerke - 1:
		return GameData.TREPPE_ABWAERTS
	return GameData.TREPPE_AUFWAERTS


func _aktion_oeffnen() -> void:
	_aktion_menue.popup(Rect2i(Vector2i(_aktion_knopf.get_screen_position() + Vector2(0, _aktion_knopf.size.y)), Vector2i.ZERO))


## Rechtsklick auf ein Feld: das Feld wird markiert und das Aktionsmenü öffnet sich an der Maus.
func _rechtsklick(feld: Vector2i, bildschirm: Vector2i) -> void:
	if feld == OHNE_FELD:
		return
	_waehle(feld)
	_aktion_menue.popup(Rect2i(bildschirm, Vector2i.ZERO))


## Führt die gewählte Aktion auf dem markierten Feld aus und baut die Auswahl neu auf.
func _aktion_gewaehlt(nr: int) -> void:
	var a: Dictionary = _aktion_liste[nr]
	_zuletzt.merke(a)
	match a.kind:
		"treppe_start", "treppe_ende":
			_treppe_klick(_markiert, true)
		"treppe_entfernen":
			_treppe_klick(_markiert, false)
		"treppe_abbrechen":
			_treppe_start = Vector2i(-1, -1)
			_meldung.text = Texte.t("editor.treppe_abgebrochen")
		_:
			_fuehre_aus(_markiert, a)
	_waehle(_markiert)


## Auswahl: Das Feld wird markiert und sein Inhalt steht in der Infozeile.
func _waehle(feld: Vector2i) -> void:
	_markiert = feld
	_zeige_wert(feld)
	_zeige_aktionen(feld)
	_ansicht.auswahl = feld
	_ansicht.queue_redraw()
	_info.text = _beschreibe_feld(feld) if feld != OHNE_FELD else ""


## Zeigt den Wert des Gegenstands auf dem Feld in der Leiste. Ohne Beute bleibt der Wert für den nächsten Gegenstand stehen.
func _zeige_wert(feld: Vector2i) -> void:
	var eintrag := GebaeudeBeute.eintrag_bei(_daten, feld)
	if not eintrag.is_empty() and not eintrag.get("leer", false):
		_beute_wert.set_value_no_signal(int(eintrag.value))


## Ändert den Wert des markierten Gegenstands. Deko hat keinen Wert, daher bleibt sie unverändert.
func _wert_geaendert(neu: float) -> void:
	var eintrag := GebaeudeBeute.eintrag_bei(_daten, _markiert)
	if eintrag.is_empty() or eintrag.get("leer", false) or int(eintrag.value) == int(neu):
		return
	_fuehre_aus(_markiert, _aktion(_markiert, "beute_wert", "", Texte.t("editor.aktion_beute_wert") % int(neu), {"wert": int(neu)}), "beute_wert:%s" % _markiert)
	_waehle(_markiert)


func _beschreibe_feld(feld: Vector2i) -> String:
	var z := _zeichen_bei(feld)
	if z == "":
		return ""
	var text := Texte.t("editor.info") % [feld.x, feld.y, _feldart(z)]
	for l in _daten.get("loot", []):
		if Sim._v2i(l.pos) == feld:
			text += Texte.t("editor.info_beute") % Texte.t(str(l.get("name", GameData.ITEMS.get(l.id, {}).get("name", l.id))))
			if not l.get("leer", false):
				text += " (%s)" % GameData.wert_text(int(l.value), 2)
			if l.get("leer", false):
				text += Texte.t("editor.info_leer")
	for id in _daten.get("points", {}):
		if Sim._v2i(_daten.points[id]) == feld:
			text += Texte.t("editor.info_punkt") % id
	var moebel := GebaeudeMoebel.objekt_bei(_daten, feld)
	if not moebel.is_empty():
		text += Texte.t("editor.info_blick") % Texte.t("editor.blick_" + _blick_von(moebel))
	return text


## Alle Möbel mit ihrer Blickrichtung für den Pfeil im Grundriss.
func _blick_objekte() -> Array:
	var ergebnis := []
	for o in _daten.get("moebel", []):
		var kopie: Dictionary = o.duplicate()
		kopie["blick"] = _blick_von(o)
		ergebnis.append(kopie)
	for l in _daten.get("loot", []):
		var feld := Sim._v2i(l.pos)
		var blick := GebaeudeBeute.wand_blick(_daten, feld)
		if GameData.ITEMS.get(l.id, {}).get("unter", "") == "gemaelde" and blick != "":
			ergebnis.append({"pos": [feld.x, feld.y], "breite": 1, "tiefe": 1, "blick": blick})
	return ergebnis


## Blickrichtung eines Möbels: die gespeicherte, sonst die, die das Spiel nach den Wänden wählt.
func _blick_von(o: Dictionary) -> String:
	if o.has("blick"):
		return o.blick
	var a := GebaeudeMoebel.anker(o)
	var b := a + Vector2i(int(o.breite), int(o.tiefe))
	var sb := Sim.SUB
	return ExecWelt.blick_name(ExecWelt.moebel_front(_daten, [a.x * sb, a.y * sb, b.x * sb, b.y * sb]))


func _feldart(z: String) -> String:
	match z:
		".":
			return Texte.t("editor.feld_boden")
		"o":
			return Texte.t("editor.feld_aussen")
		"W":
			return Texte.t("editor.feld_wand")
		"D":
			return Texte.t("editor.feld_tuer")
		"F":
			return Texte.t("editor.feld_fenster")
		"T":
			return Texte.t("editor.feld_treppe")
		"H", "K", "C", "S":
			return Texte.t("code.%s" % z.to_lower())
	if z in GebaeudeMoebel.CODES:
		return Texte.t("moebel.%s" % z.to_lower())
	return Texte.t("editor.feld_objekt") % z


## Das Menü zeigt nur die Aktionen für das markierte Feld. Nicht mögliche sind ausgegraut, mit Grund.
## Alle Aktionen, die auf diesem Feld in Frage kommen, jede mit ihrem Prüfergebnis.
func _aktionen(feld: Vector2i) -> Array:
	var z := _zeichen_bei(feld)
	var bauteile := _bauteile_aktionen(feld, z)
	var einrichtung := _einrichtung_aktionen(feld, z)
	var aendern := _aendern_aktionen(feld, z)
	# Auf einem Objekt liegt entweder Beute (mit Wert, mitnehmbar) oder Deko (ohne Wert). Beide Listen zeigen jeden Gegenstand einmal.
	var traegt := z != "" and not z in GebaeudeBeute.OHNE_BEUTE
	var beute := []
	var deko := []
	if traegt and GebaeudeBeute.eintrag_bei(_daten, feld).is_empty():
		beute = _beute_gruppen(feld, false)
		if z == "." or z in GebaeudeMoebel.CODES:
			deko = _beute_gruppen(feld, true)
	elif traegt:
		aendern.append(_aktion(feld, "beute_entfernen", "", Texte.t("editor.aktion_beute_entfernen")))
	var baum := []
	if not bauteile.is_empty():
		baum.append(_gruppe("editor.gruppe_bauteile", bauteile))
	var einrichten: Array = einrichtung + deko
	if not einrichten.is_empty():
		baum.append(_gruppe("editor.gruppe_einrichtung", einrichten))
	if not beute.is_empty():
		baum.append(_gruppe("editor.gruppe_beute", beute))
	if not aendern.is_empty():
		baum.append(_gruppe("editor.gruppe_aendern", aendern))
	return baum

# Bauteile je Feldart: Wand setzen, Tür und Fenster in einer Wand, Fluchtwagen und Treppe.
func _bauteile_aktionen(feld: Vector2i, z: String) -> Array:
	var bauteile := []
	if z == "." or z == "o":
		bauteile.append(_aktion(feld, "zeichen", "W", Texte.t("editor.aktion_wand")))
	if z == "W":
		bauteile.append(_gruppe("editor.gruppe_tuer", [
			_gruppe("editor.gruppe_aussentuer", _material_aktionen(feld, "eingang_setzen", "")),
			_gruppe("editor.gruppe_innentuer", _material_aktionen(feld, "zeichen", "D")),
		]))
		bauteile.append(_gruppe("editor.gruppe_fenster", [
			_aktion(feld, "zeichen", "F", Texte.t("editor.aktion_fenster")),
			_aktion(feld, "fenster_sicher", "", Texte.t("editor.aktion_fenster_sicher")),
		]))
	if z == "o":
		bauteile.append(_aktion(feld, "fluchtwagen", "", Texte.t("editor.aktion_fluchtwagen")))
	if z == "." and _treppe_start.x < 0:
		bauteile.append(_aktion(feld, "treppe_start", "", Texte.t("editor.aktion_treppe_start")))
	if _treppe_start.x >= 0 and feld != _treppe_start:
		bauteile.append(_aktion(feld, "treppe_ende", "", Texte.t("editor.aktion_treppe_ende")))
	if _treppe_start.x >= 0:
		bauteile.append(_aktion(feld, "treppe_abbrechen", "", Texte.t("editor.aktion_treppe_abbrechen")))
	return bauteile

# Einrichtung auf freiem Feld: eine Gruppe mit allen Möbelarten.
func _einrichtung_aktionen(feld: Vector2i, z: String) -> Array:
	var einrichtung := []
	if z == ".":
		var moebel := []
		for code in GebaeudeMoebel.CODES:
			moebel.append_array(_moebel_aktionen(feld, code))
		einrichtung.append(_gruppe("editor.gruppe_moebel", moebel))
	return einrichtung

# Ändern des vorhandenen Stücks: Treppe entfernen, Möbel drehen und entfernen, Fenster- und Türschalter, Feld löschen.
func _aendern_aktionen(feld: Vector2i, z: String) -> Array:
	var aendern := []
	if z == "T":
		aendern.append(_aktion(feld, "treppe_entfernen", "", Texte.t("editor.aktion_treppe_entfernen")))
	if z in GebaeudeMoebel.CODES:
		aendern.append(_aktion(feld, "moebel_drehen", "", Texte.t("editor.aktion_moebel_drehen")))
		aendern.append(_aktion(feld, "moebel_entfernen", "", Texte.t("editor.aktion_moebel_entfernen")))
	if z == "F":
		var sicher := GebaeudeFenster.ist_sicher(_daten, feld)
		aendern.append(_aktion(feld, "schalter", "", Texte.t("editor.aktion_schalter") % Texte.t("fenster.sicher_nein" if sicher else "fenster.sicher_ja")))
	if z == "D":
		var andere := "stahl" if _material_bei(feld) == "holz" else "holz"
		aendern.append(_aktion(feld, "tuer_material", andere, Texte.t("editor.aktion_material_%s" % andere)))
		if GebaeudeEingang.ist_eingang(_daten, feld):
			aendern.append(_aktion(feld, "eingang_aufheben", "", Texte.t("editor.aktion_eingang_aufheben")))
		else:
			aendern.append(_aktion(feld, "eingang", "", Texte.t("editor.aktion_eingang")))
	if z == "W" or z == "D" or z == "F":
		var art := Texte.t("editor.feld_aussentuer") if GebaeudeEingang.ist_eingang(_daten, feld) else _feldart(z)
		aendern.append(_aktion(feld, "zeichen", ".", Texte.t("editor.aktion_loeschen") % art))
	return aendern


## Eine Tür je Material, Holz und Metall nebeneinander.
func _material_aktionen(feld: Vector2i, kind: String, param: String) -> Array:
	return ["holz", "stahl"].map(func(m: String) -> Dictionary: return _aktion(feld, kind, param, Texte.t("editor.material_%s" % m), {"material": m}))


## Das Material der Tür an diesem Feld. Türen ohne Angabe sind aus Holz.
func _material_bei(feld: Vector2i) -> String:
	for t in _daten.get("doors", []):
		if Sim._v2i(t.pos) == feld:
			return str(t.get("kind", "holz"))
	return "holz"


func _gruppe(schluessel: String, kinder: Array) -> Dictionary:
	return {"name": Texte.t(schluessel), "kinder": kinder}


## Gegenstände nach Kategorie und Untergruppe aus den Spieldaten. Ohne deko: Beute, also alle Gegenstände außer Deko.
## Mit deko: nur Deko-Gegenstände, ohne Wert. Gegenstand ohne Untergruppe steht direkt unter der Kategorie.
func _beute_gruppen(feld: Vector2i, deko: bool) -> Array:
	var kategorien := {}
	for id in GameData.ITEMS:
		var it: Dictionary = GameData.ITEMS[id]
		if deko != (it.kat == "deko"):
			continue
		# "menue" ordnet einen Gegenstand im Menü anders ein, zum Beispiel Doppelstücke fürs Prüfgebäude
		var kat: String = it.get("menue", it.kat)
		var teil: Dictionary = kategorien.get_or_add(kat, {"direkt": [], "unter": {}})
		var zusatz := {"wert": 0, "deko": true} if deko else {"wert": int(_beute_wert.value), "deko": false}
		var aktion := _aktion(feld, "beute_setzen", id, Texte.t(it.name), zusatz)
		if it.unter == "" or it.has("menue"):
			teil.direkt.append(aktion)
		else:
			teil.unter.get_or_add(it.unter, []).append(aktion)
	if kategorien.has("pruefung"):  # ans Ende: im Spiel kommt diese Gruppe nicht vor
		var pruefung: Dictionary = kategorien.pruefung
		kategorien.erase("pruefung")
		kategorien["pruefung"] = pruefung
	return kategorien.keys().map(func(kat: String) -> Dictionary:
		var teil: Dictionary = kategorien[kat]
		var kinder: Array = teil.unter.keys().map(func(u: String) -> Dictionary: return _gruppe("beute.unter.%s" % u, teil.unter[u]))
		kinder.append_array(teil.direkt)
		return _gruppe("editor.kat_%s" % kat, kinder))


## Eine Aktion mit ihrer Prüfung. Treppen werden nicht vorab geprüft, weil sie erst beim zweiten Klick entstehen.
func _aktion(feld: Vector2i, kind: String, param: String, name: String, zusatz: Dictionary = {}) -> Dictionary:
	var a := {"kind": kind, "param": param, "name": name, "sperre": false, "grund": "", "hinweis": "", "bild": _bild_fuer(feld, kind, param)}
	a.merge(zusatz)
	return a if kind.begins_with("treppe_") else _mit_pruefung(feld, a)


func _mit_pruefung(feld: Vector2i, a: Dictionary) -> Dictionary:
	a.merge(_pruefe_aktion(feld, a), true)
	return a


## Probiert eine Aktion auf einer Kopie aus. Ergebnis: sperre (nicht möglich), grund (Text) und hinweis (Regelmeldung, sonst leer).
## Gesperrt ist nur, was der Befehl selbst nicht ausführen kann. Regelverletzungen erscheinen als Hinweis; der Bauherr entscheidet.
func _pruefe_aktion(feld: Vector2i, a: Dictionary) -> Dictionary:
	var basis := Regeln.lokal(_zid, _daten)
	var probe := EditorVerlauf.kopie(_daten)
	var fehler := _wende_an(probe, feld, a)
	if fehler != "":
		return {"sperre": true, "grund": Texte.t(fehler), "hinweis": ""}
	var neu := Regeln.neu_gegen(basis, Regeln.lokal(_zid, probe))
	return {"sperre": false, "grund": "", "hinweis": Regeln.beschreibe(neu[0]) if not neu.is_empty() else ""}


## Ziehen mit der Maus: das Möbel oder der Gegenstand auf dem Startfeld kommt auf das Zielfeld. Die Regeln prüft
## dieselbe Aktion wie beim Neusetzen. Ist auf dem Startfeld nichts, zählt es als Klick auf das Startfeld.
func _verschieben_gewaehlt(von: Vector2i, nach: Vector2i) -> void:
	if not GebaeudeVerschieben.ist_verschiebbar(_daten, von):
		_waehle(von)
		return
	var nur_beute := _ansicht.mit_umschalt
	var erfolg := Texte.t("editor.verschoben") % [nach.x, nach.y]
	if not nur_beute and not GebaeudeVerschieben.stueck(_daten, von).is_empty() and not GebaeudeBeute.eintrag_bei(_daten, von).is_empty():
		erfolg += " " + Texte.t("editor.verschieben_umschalt")
	_fuehre_aus(von, {"kind": "verschieben", "param": "", "name": Texte.t("editor.aktion_verschieben"), "ziel": nach, "nur_beute": nur_beute, "erfolg": erfolg})
	_waehle(nach)


## Führt eine Aktion aus, wenn sie nicht verboten ist. Die Änderung landet im Verlauf (Rückgängig).
func _fuehre_aus(feld: Vector2i, a: Dictionary, schluessel := "") -> void:
	var pruefung := _pruefe_aktion(feld, a)
	if pruefung.sperre:
		_meldung.text = pruefung.grund
		return
	var neu := EditorVerlauf.kopie(_daten)
	_wende_an(neu, feld, a)
	_verlauf.merken(EditorVerlauf.kopie(_daten), schluessel)
	_daten = neu
	_zeige_etage(_etage)
	_zeige_stand()
	var erfolg: String = a.get("erfolg", a.name)
	_meldung.text = Texte.t("editor.hinweis") % [erfolg, pruefung.hinweis] if pruefung.hinweis != "" else erfolg


## Ändert die Daten einer Kopie. Liefert "" bei Erfolg, sonst einen Textschlüssel.
## Eine Aktion je Möbel und Drehung. Nicht quadratische Möbel gibt es waagerecht und senkrecht, mit Maßen im Namen.
func _moebel_aktionen(feld: Vector2i, code: String) -> Array:
	var out := []
	var art := Texte.t("moebel.%s" % code.to_lower())
	var drehungen := [false, true] if GebaeudeMoebel.dreibar(code) else [false]
	for quer in drehungen:
		var g := GebaeudeMoebel.groesse_von(code, quer)
		var name := Texte.t("editor.aktion_moebel_mass") % [art, g.x, g.y]
		if GebaeudeMoebel.dreibar(code):
			name = Texte.t("editor.aktion_moebel_mass_dreh") % [art, g.x, g.y, Texte.t("editor.drehung_senkrecht" if quer else "editor.drehung_waagerecht")]
		out.append(_aktion(feld, "moebel", code, name, {"quer": quer}))
	return out


func _wende_an(d: Dictionary, feld: Vector2i, a: Dictionary) -> String:
	match a.kind:
		"zeichen":
			var alt := _zeichen_in(d, feld)
			if alt == a.param:
				return "editor.keine_aenderung"
			_setze_zeichen(d, feld, a.param)
			_tuer_liste_anpassen(d, feld, alt, a.param, a.get("material", "holz"))
			if alt == "D" and GebaeudeEingang.ist_eingang(d, feld):
				GebaeudeEingang.aufheben(d)
			return ""
		"fenster_sicher":
			if _zeichen_in(d, feld) != "W":
				return "fenster.keine_wand"
			_setze_zeichen(d, feld, "F")
			_tuer_liste_anpassen(d, feld, "W", "F")
			GebaeudeFenster.setze_sicher(d, feld, true)
			return ""
		"schalter":
			if _zeichen_in(d, feld) != "F":
				return "fenster.keine_wand"
			return GebaeudeFenster.setze_sicher(d, feld, not GebaeudeFenster.ist_sicher(d, feld))
		"moebel":
			return GebaeudeMoebel.setze(d, feld, a.param, a.get("quer", false))
		"moebel_entfernen":
			return GebaeudeMoebel.entferne(d, feld)
		"verschieben":
			return GebaeudeVerschieben.verschiebe(d, feld, a.ziel, a.nur_beute)
		"moebel_drehen":
			# Die Drehung beginnt bei der angezeigten Richtung, nicht bei Süd
			var gedreht := GebaeudeMoebel.objekt_bei(d, feld)
			if not gedreht.is_empty() and not gedreht.has("blick"):
				gedreht["blick"] = _blick_von(gedreht)
			return GebaeudeMoebel.drehe(d, feld)
		"fluchtwagen":
			return GebaeudeFluchtwagen.setze(d, feld)
		"beute_setzen":
			return GebaeudeBeute.setze(d, feld, _zeichen_in(d, feld), a.param, int(a.get("wert", 0)), bool(a.get("deko", false)))
		"beute_entfernen":
			return GebaeudeBeute.entferne(d, feld)
		"beute_wert":
			return GebaeudeBeute.setze_wert(d, feld, int(a.get("wert", 0)))
		"eingang":
			return GebaeudeEingang.setze(d, feld)
		"eingang_setzen":
			var fehler := GebaeudeEingang.setze(d, feld)
			if fehler != "":
				return fehler
			_setze_zeichen(d, feld, "D")
			_tuer_liste_anpassen(d, feld, "W", "D", a.get("material", "holz"))
			return ""
		"eingang_aufheben":
			return GebaeudeEingang.aufheben(d)
		"tuer_material":
			for t in d.get("doors", []):
				if Sim._v2i(t.pos) == feld:
					t["kind"] = a.param
					return ""
			return "editor.keine_aenderung"
	return "editor.keine_aenderung"


func _zeichen_in(d: Dictionary, feld: Vector2i) -> String:
	var karte: Array = d.get("map", [])
	if feld.y < 0 or feld.y >= karte.size():
		return ""
	var zeile: String = karte[feld.y]
	return zeile[feld.x] if feld.x >= 0 and feld.x < zeile.length() else ""


func _zeichen_bei(feld: Vector2i) -> String:
	return _zeichen_in(_daten, feld)


func _setze_zeichen(d: Dictionary, feld: Vector2i, zeichen: String) -> void:
	var zeile: String = d.map[feld.y]
	d.map[feld.y] = zeile.substr(0, feld.x) + zeichen + zeile.substr(feld.x + 1)


## Treppe: Linksklick setzt die erste Stufe, danach die Stufe auf der anderen Etage. Rechtsklick entfernt die Treppe.
func _treppe_klick(feld: Vector2i, links: bool) -> void:
	if not links:
		var vorher := EditorVerlauf.kopie(_daten)
		var fehler := GebaeudeTreppe.loesche(_daten, feld)
		if fehler != "":
			_meldung.text = Texte.t(fehler)
			return
		_verlauf.merken(vorher)
		_zeige_etage(_etage)
		_zeige_stand()
		_meldung.text = Texte.t("editor.treppe_entfernt")
		return
	if _treppe_start.x < 0:
		_treppe_start = feld
		_meldung.text = Texte.t("editor.treppe_erste_stufe")
		return
	var vorher_verbinden := EditorVerlauf.kopie(_daten)
	var fehler_verbinden := GebaeudeTreppe.verbinde(_daten, _treppe_start, feld)
	if fehler_verbinden != "":
		_meldung.text = Texte.t(fehler_verbinden)
		return
	_verlauf.merken(vorher_verbinden)
	_treppe_start = Vector2i(-1, -1)
	_zeige_etage(_etage)
	_zeige_stand()
	_meldung.text = Texte.t("editor.treppe_verbunden")


## Türen und Fenster stehen zusätzlich in der Türliste. Entstehen oder verschwinden sie, wird die Liste angepasst.
func _tuer_liste_anpassen(d: Dictionary, feld: Vector2i, alt: String, neu: String, material: String = "holz") -> void:
	var liste: Array = d.get("doors", [])
	if neu == "D":
		liste.append({"cplx": 35, "id": "tuer_%d_%d" % [feld.x, feld.y], "kind": material, "locked": true, "pos": [feld.x, feld.y], "res": 30, "stil": "haus"})
	elif neu == "F":
		liste.append({"cplx": 15, "id": "fenster_%d_%d" % [feld.x, feld.y], "kind": "glas", "locked": true, "pos": [feld.x, feld.y], "res": 15, "sicher": false})
	elif alt == "D" or alt == "F":
		for i in range(liste.size() - 1, -1, -1):
			if Sim._v2i(liste[i].pos) == feld:
				liste.remove_at(i)
	d["doors"] = liste


## Dialog für die Grundfläche: Felder je Seite hinzufügen oder abschneiden. Bestätigt wird mit dem Knopf unten.
func _baue_grund_dialog() -> void:
	_grund_dialog = AcceptDialog.new()
	_grund_dialog.title = Texte.t("editor.grundflaeche_titel")
	_grund_dialog.ok_button_text = Texte.t("editor.grundflaeche")
	_grund_dialog.confirmed.connect(_grundflaeche_anwenden)
	add_child(_grund_dialog)
	var zeilen := VBoxContainer.new()
	_grund_dialog.add_child(zeilen)
	_groesse_info = Label.new()
	zeilen.add_child(_groesse_info)
	var rand := HBoxContainer.new()
	zeilen.add_child(rand)
	for seite in ["editor.links", "editor.oben", "editor.rechts", "editor.unten"]:
		var beschriftung := Label.new()
		beschriftung.text = Texte.t(seite)
		rand.add_child(beschriftung)
		var feld := SpinBox.new()
		feld.min_value = -20
		feld.max_value = 20
		_rand.append(feld)
		rand.add_child(feld)


## Rahmen links neben dem Grundriss: je Fläche des Gebäudes eine Frage mit der Auswahl darunter.
func _baue_flaechen_rahmen() -> PanelContainer:
	var rahmen := PanelContainer.new()
	rahmen.custom_minimum_size = Vector2(FLAECHEN_BREITE, 0)
	var spalte := VBoxContainer.new()
	rahmen.add_child(spalte)
	# Die Liste der Flächen darf nicht die Höhe des Fensters sprengen: sie scrollt in ihrem Bereich
	var rollen := ScrollContainer.new()
	rollen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_flaechen_kopf = UI.button(Texte.t("editor.flaechen_titel"), func() -> void: _klappe_flaechen(rahmen, rollen))
	_flaechen_kopf.flat = true
	_flaechen_kopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_flaechen_kopf.icon = UI.pfeil("links")
	spalte.add_child(_flaechen_kopf)
	spalte.add_child(rollen)
	var zeilen := VBoxContainer.new()
	zeilen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollen.add_child(zeilen)
	for rolle in GebaeudeOberflaeche.ROLLEN:
		var frage := Label.new()
		frage.text = Texte.t("editor.flaeche_" + rolle)
		frage.autowrap_mode = TextServer.AUTOWRAP_WORD
		zeilen.add_child(frage)
		var gruppe := ButtonGroup.new()
		var galerie := GridContainer.new()
		galerie.columns = 2
		galerie.add_child(_flaechen_knopf(rolle, "", gruppe))
		for id in GebaeudeOberflaeche.auswahl(rolle):
			galerie.add_child(_flaechen_knopf(rolle, id, gruppe))
		zeilen.add_child(galerie)
		_flaechen[rolle] = gruppe
	_klappe_flaechen(rahmen, rollen)  # beim Öffnen ist alles zugeklappt
	return rahmen


## Zugeklappt bleibt von der Flächenauswahl nur der Pfeil; der Grundriss bekommt den Platz.
func _klappe_flaechen(rahmen: Control, rollen: Control) -> void:
	rollen.visible = not rollen.visible
	rahmen.custom_minimum_size.x = FLAECHEN_BREITE if rollen.visible else 0
	_flaechen_kopf.text = Texte.t("editor.flaechen_titel") if rollen.visible else ""
	_flaechen_kopf.tooltip_text = "" if rollen.visible else Texte.t("editor.flaechen_titel")
	_flaechen_kopf.icon = UI.pfeil("links" if rollen.visible else "rechts")


## Eine Kachel der Galerie: Vorschaubild und Name. "" ist die Standard-Kachel ohne Bild.
func _flaechen_knopf(rolle: String, id: String, gruppe: ButtonGroup) -> Button:
	var knopf := Button.new()
	knopf.toggle_mode = true
	knopf.button_group = gruppe
	knopf.set_meta("id", id)
	knopf.custom_minimum_size = FLAECHEN_KACHEL
	knopf.expand_icon = true
	knopf.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	knopf.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	knopf.clip_text = true
	knopf.icon = _flaechen_bild(id)
	knopf.text = Texte.t("oberflaeche." + id) if id != "" else Texte.t("editor.flaeche_standard")
	_passe_schrift_an(knopf)
	knopf.tooltip_text = Texte.t("editor.tipp_flaeche")
	for zustand in ["pressed", "hover_pressed"]:
		knopf.add_theme_stylebox_override(zustand, _gewaehlt_rahmen())
	knopf.pressed.connect(func(): _setze_flaeche(rolle, id))
	return knopf


## Verkleinert die Schrift, bis auch ein langer Name wie „Kopfsteinpflaster“ ganz auf die Kachel passt.
func _passe_schrift_an(knopf: Button) -> void:
	var schrift := ThemeDB.fallback_font
	var groesse := ThemeDB.fallback_font_size
	while groesse > 9 and schrift.get_string_size(knopf.text, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x > FLAECHEN_KACHEL.x - 14.0:
		groesse -= 1
	knopf.add_theme_font_size_override("font_size", groesse)


func _gewaehlt_rahmen() -> StyleBoxFlat:
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.08, 0.08, 0.08)
	stil.border_color = FLAECHEN_RAHMEN
	stil.set_border_width_all(4)
	stil.set_content_margin_all(6)
	return stil


## Vorschaubild einer Kachel aus assets/tiles. Ohne Datei bleibt die Kachel ohne Bild.
func _flaechen_bild(id: String) -> Texture2D:
	if id == "":
		return null
	var pfad := "res://assets/tiles/%s.png" % GameData.OBERFLAECHEN[id].datei
	return load(pfad) if ResourceLoader.exists(pfad) else null


## Zeigt die Auswahl der vier Flächen für das geladene Gebäude. Fehlt eine Angabe, steht "Standard".
func _zeige_flaechen() -> void:
	var angaben: Dictionary = _daten.get("oberflaeche", {})
	for rolle in _flaechen:
		var wert := str(angaben.get(rolle, ""))
		for knopf in (_flaechen[rolle] as ButtonGroup).get_buttons():
			knopf.set_pressed_no_signal(knopf.get_meta("id") == wert)


func _setze_flaeche(rolle: String, id: String) -> void:
	var vorher := EditorVerlauf.kopie(_daten)
	var fehler := GebaeudeOberflaeche.setze(_daten, rolle, id)
	if fehler != "":
		_meldung.text = Texte.t(fehler)
		_zeige_flaechen()
		return
	_verlauf.merken(vorher)
	_zeige_stand()
	_meldung.text = Texte.t("editor.flaeche_gesetzt")


func _grundflaeche_oeffnen() -> void:
	_aktualisiere_groesse()
	_grund_dialog.popup_centered()


## Grundfläche um die eingetragenen Felder je Seite ändern. Bei Fehler bleibt die Datei unverändert.
func _grundflaeche_anwenden() -> void:
	var vorher := EditorVerlauf.kopie(_daten)
	var fehler := GebaeudeGroesse.aendere(_daten, int(_rand[0].value), int(_rand[1].value), int(_rand[2].value), int(_rand[3].value))
	if fehler != "":
		_meldung.text = Texte.t(fehler)
		return
	_verlauf.merken(vorher)
	for feld in _rand:
		feld.value = 0
	_zeige_etage(_etage)
	_aktualisiere_groesse()
	_zeige_stand()
	_meldung.text = Texte.t("editor.grundflaeche_neu")


## Zeigt die aktuelle Größe der Karte, damit man Änderungen an der Grundfläche gegen den Stand prüfen kann.
func _aktualisiere_groesse() -> void:
	var karte: Array = _daten.get("map", [])
	var breite := String(karte[0]).length() if not karte.is_empty() else 0
	_groesse_info.text = Texte.t("editor.groesse_karte") % [breite, karte.size()]


func _rueckgaengig() -> void:
	if not _verlauf.kann_zurueck():
		_meldung.text = Texte.t("editor.nichts_rueckgaengig")
		return
	_daten = _verlauf.rueckgaengig(_daten)
	_zeige_etage(_etage)
	_zeige_flaechen()
	_zeige_stand()


func _wiederholen() -> void:
	if not _verlauf.kann_wiederholen():
		_meldung.text = Texte.t("editor.nichts_wiederholen")
		return
	_daten = _verlauf.wiederholen(_daten)
	_zeige_etage(_etage)
	_zeige_flaechen()
	_zeige_stand()


## Ein Feld eines Strichs: tut, was das Werkzeug dort tun kann. Felder ohne Wirkung bleiben unberührt.
func _male(feld: Vector2i) -> void:
	_markiert = feld
	_ansicht.auswahl = feld
	_wirke(_werkzeuge.aktiv, feld, "strich:%d" % _strich)
	_ansicht.queue_redraw()


func _wirke(werkzeug: String, feld: Vector2i, schluessel := "") -> void:
	var befehl := EditorWerkzeuge.befehl(werkzeug, _zeichen_bei(feld), not GebaeudeBeute.eintrag_bei(_daten, feld).is_empty())
	if befehl.is_empty():
		return
	if befehl.kind == "treppe_entfernen":
		_treppe_klick(feld, false)
	else:
		_fuehre_aus(feld, befehl, schluessel)


## Escape hebt Werkzeug und Auswahl auf, Entf entfernt. Strg+S speichert, Strg+Z nimmt zurück, Strg+Y oder Strg+Umschalt+Z wiederholt.
func _unhandled_key_input(event: InputEvent) -> void:
	var taste := event as InputEventKey
	if taste == null or not taste.pressed:
		return
	if taste.keycode == KEY_ESCAPE:
		_werkzeuge.waehle("auswahl")
		_waehle(OHNE_FELD)
		return
	if taste.keycode == KEY_DELETE:
		if _markiert != OHNE_FELD:
			_wirke("loeschen", _markiert)
			_waehle(_markiert)
		return
	var nummer := taste.keycode - KEY_1
	if not taste.ctrl_pressed and nummer >= 0 and nummer < EditorWerkzeuge.WERKZEUGE.size():
		_werkzeuge.waehle(EditorWerkzeuge.WERKZEUGE[nummer])
		return
	if not taste.ctrl_pressed:
		return
	if taste.keycode == KEY_Z and not taste.shift_pressed:
		_rueckgaengig()
	elif taste.keycode == KEY_Y or (taste.keycode == KEY_Z and taste.shift_pressed):
		_wiederholen()
	elif taste.keycode == KEY_S:
		_speichern()
	elif taste.keycode == KEY_0:
		_ansicht.setze_zoom(1.0)


## Regeln prüfen: alle Hinweise stehen als Liste rechts, die Meldung nennt nur die Anzahl.
func _pruefen() -> void:
	_befunde.visible = true
	var befunde := _aktualisiere_befunde()
	var fehler := Regeln.harte(befunde).size()
	_meldung.text = Texte.t("regel.ok") if befunde.is_empty() else Texte.t("regel.anzahl") % [fehler, befunde.size() - fehler]


func _aktualisiere_befunde() -> Array:
	_befunde_veraltet = false
	var befunde := Regeln.pruefe(_zid, _daten)
	_befunde.zeige(befunde, _daten.get("floors", []))
	return befunde


## Zeigt die Etage des Feldes, markiert es und rollt es in die Mitte.
func _springe_zu(feld: Vector2i) -> void:
	var etagen: Array = _daten.get("floors", [])
	for nr in etagen.size():
		if feld.y >= int(etagen[nr].rows[0]) and feld.y < int(etagen[nr].rows[1]):
			_zeige_etage(nr)
	_waehle(feld)
	_ansicht.zeige_feld(feld)


## Speichert immer. Regelverletzungen stehen danach als Hinweis in der Meldung; der Bauherr entscheidet.
## Liefert, ob das Schreiben geklappt hat.
func _speichern() -> bool:
	_beute_wert.apply()  # Strg+S: ein getippter Wert ohne Eingabetaste zählt mit
	var befunde := Regeln.pruefe(_zid, _daten)
	GebaeudeDatei.aktualisiere_zeichnung(_daten)
	DirAccess.make_dir_recursive_absolute(GebaeudeDatei.ordner())
	if not GebaeudeDatei.speichere(GebaeudeDatei.ordner().path_join("%s.json" % _zid), _daten):
		_meldung.text = Texte.t("editor.speichern_fehlschlag")
		return false
	_sicherung.merke(_daten)
	_zeige_stand()
	if befunde.is_empty():
		_meldung.text = Texte.t("editor.gespeichert") % _name(_zid)
	else:
		_meldung.text = Texte.t("editor.gespeichert_hinweis") % [_name(_zid), Regeln.beschreibe(befunde[0])]
	return true
