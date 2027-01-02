extends Control
## Gebäude-Editor: Eigenständige Szene, die dieselben Gebäudedateien wie das Spiel bearbeitet.
## Starten: godot --path godot res://scenes/editor/gebaeude_editor.tscn
## Bedienung: links die Leiste zum Setzen, rechts die Eigenschaften des angeklickten Feldes mit Wert und Aktionen.
## Rechtsklick beendet das Setzen. Was nicht geht, ist gesperrt oder wird mit Grund gemeldet.
## Tasten: 1 bis 5 wählen das Werkzeug, Entf entfernt, Strg+S speichert, Strg+Z nimmt zurück, Strg+Y wiederholt,
## Strg+0 setzt den Zoom zurück, Esc hebt Werkzeug und Auswahl auf.
## Jede Änderung wird vor dem Ausführen geprüft (docs/RAUMREGELN.md, Abschnitt 7a).

const AUSWAHL := "auswahl"
const OHNE_FELD := Vector2i(-1, -1)
## Alle Zeichen der Karte, in der Reihenfolge der Legende: Umgebung, Bauteile, Bedienstellen, Einrichtung.
const LEGENDE_ZEICHEN := [".", "o", "W", "D", "F", "T", "H", "K", "C", "S"]
const FARBE_SPERRE := Color(0.95, 0.25, 0.25)

var _auswahl: OptionButton
var _ansicht: GrundrissAnsicht
var _meldung: Label  # Ergebnis der letzten Aktion, unten rechts
var _status: Label  # was der nächste Klick tut, unten links
var _zid := ""
var _daten := {}
var _etage := 0
var _rand: Array[SpinBox] = []
var _verlauf := EditorVerlauf.new()
var _sicherung: EditorSicherung
var _werkzeuge: EditorWerkzeuge
var _strich := 0  # Nummer des Strichs: alle Felder eines Strichs sind ein Schritt im Verlauf
var _treppe_start := Vector2i(-1, -1)
## Alle Aktionen des markierten Feldes als Blätter, in der Reihenfolge des Menüs. Die Nummer im Menü ist der Index hier.
var _aktion_liste: Array = []
var _markiert := OHNE_FELD
var _neu_dialog: AcceptDialog
var _grund_dialog: AcceptDialog
var _flaechen: Dictionary = {}  # Rolle -> ButtonGroup der Kachel-Galerie
var _legende: HFlowContainer
var _befunde: EditorBefunde
var _rechts: Einschub  # Eigenschaften und Befunde als zwei Karten
var _palette: EditorPalette
var _pinsel := {}  # gewählte Kachel der Leiste, leer beim Arbeiten mit den Werkzeugen
var _modus: EditorModus
var _zuletzt := Callable()  # holt das zuletzt benutzte Werkzeug oder die Kachel zurück (Leertaste)
var _vor_strich := {}  # Stand beim Beginn eines Strichs
var _eigenschaften: EditorEigenschaften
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
		_beenden()


## Schließt den Editor; bei ungespeicherten Änderungen kommt vorher die Frage.
func _beenden() -> void:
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
	kopf.add_child(_baue_menue("editor.menue_datei", [["editor.neu", func() -> void: _sicherung.frage(_daten, _neu_oeffnen), "editor.tipp_neu"], ["editor.speichern", _speichern, "editor.tipp_speichern"],
		["editor.beenden", _beenden, "editor.tipp_beenden"]]))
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


# Aktionsleiste: die Werkzeuge.
func _baue_aktionsleiste(spalte: VBoxContainer) -> void:
	var leiste := HFlowContainer.new()
	_werkzeuge = EditorWerkzeuge.new()
	_werkzeuge.gewechselt.connect(_werkzeug_gewechselt)
	leiste.add_child(_werkzeuge)
	spalte.add_child(UI.klappbar("editor.werkzeuge", Texte.t("editor.werkzeuge"), leiste))


## Statuszeile unter dem Grundriss: links der nächste Klick, rechts die letzte Meldung.
func _baue_statuszeile(spalte: VBoxContainer) -> void:
	var rahmen := PanelContainer.new()
	spalte.add_child(rahmen)
	var rand := MarginContainer.new()
	for seite in ["left", "right"]:
		rand.add_theme_constant_override("margin_" + seite, 10)
	rahmen.add_child(rand)
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 24)
	rand.add_child(zeile)
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	zeile.add_child(_status)
	_meldung = Label.new()
	zeile.add_child(_meldung)

# Mitte: Flächenrahmen links, Grundrissansicht in der Mitte, Legende darunter.
func _baue_mitte(spalte: VBoxContainer) -> void:
	var mitte := HBoxContainer.new()
	mitte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spalte.add_child(mitte)
	_palette = EditorPalette.new()
	_palette.gewaehlt.connect(_pinsel_gewaehlt)
	_baue_flaechen(_palette.inhalte.flaechen)
	mitte.add_child(_palette)
	# Rollbereich, damit ein großer Grundriss nicht über den Rand hinausragt; kleiner Grundriss bleibt zentriert
	var rollen := ScrollContainer.new()
	rollen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var zentrum := CenterContainer.new()
	zentrum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zentrum.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollen.add_child(zentrum)
	_modus = EditorModus.new(rollen)
	mitte.add_child(_modus)
	_ansicht = GrundrissAnsicht.new()
	_ansicht.feld_geklickt.connect(_klick)
	_ansicht.feld_rechtsgeklickt.connect(_rechtsklick)
	_ansicht.feld_verschoben.connect(_verschieben_gewaehlt)
	_ansicht.feld_ueberfahren.connect(_zeige_vorschau)
	_ansicht.strich_begonnen.connect(_strich_beginnt)
	_ansicht.feld_gemalt.connect(_male)
	_ansicht.strich_beendet.connect(_strich_endet)
	_ansicht.beschreibe = _beschreibe_feld
	_ansicht.focus_mode = Control.FOCUS_CLICK  # ein Klick beendet die Eingabe im Wertfeld, bevor das Feld wechselt
	zentrum.add_child(_ansicht)
	_baue_rechts(mitte)
	_baue_statuszeile(spalte)
	_baue_legende()

## Rechts neben dem Grundriss: Eigenschaften und Prüfergebnisse in einer Spalte. Wer die Befunde wählt, prüft neu.
func _baue_rechts(mitte: HBoxContainer) -> void:
	_eigenschaften = EditorEigenschaften.new()
	_eigenschaften.aktion_gewaehlt.connect(_aktion_gewaehlt)
	_eigenschaften.wert_geaendert.connect(_wert_geaendert)
	_befunde = EditorBefunde.new()
	_befunde.feld_gewaehlt.connect(_springe_zu)
	_rechts = Einschub.new("editor.rechts", true, true)
	_rechts.custom_minimum_size = Vector2(EditorBefunde.BREITE, 0)
	_rechts.add("eigenschaften", Texte.t("editor.eigenschaften"), _eigenschaften)
	_rechts.add("befunde", Texte.t("editor.befunde"), _befunde)
	_rechts.fertig("eigenschaften")
	_rechts.register.waehle("eigenschaften")  # der Editor beginnt immer mit den Eigenschaften
	_rechts.register.gewaehlt.connect(func(karte: String) -> void:
		if karte == "befunde" and not _daten.is_empty():
			_aktualisiere_befunde())
	mitte.add_child(_rechts)
	mitte.add_child(_rechts.rand)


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
	_palette.zeige_bilder()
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
	var moebelbilder := EditorBilder.im_grundriss(karte, _ansicht.blick_objekte.filter(func(o): return o.has("code")) + _theken(karte))
	_ansicht.bilder = EditorBilder.deko(_daten.get("deko", [])) + moebelbilder + EditorBilder.beute(_daten, moebelbilder.map(func(b): return b.feld))
	_ansicht.von = 0
	_ansicht.bis = karte.size()
	if not etagen.is_empty():
		_ansicht.von = int(etagen[nr].rows[0])
		_ansicht.bis = int(etagen[nr].rows[1])
	_ansicht.passe_groesse_an()


## Was man mit dem Stück auf dem Feld tun kann: drehen, entfernen, Schalter. Ohne Feld nichts.
func _feld_aktionen(feld: Vector2i) -> Array:
	if feld == OHNE_FELD:
		return []
	return _aendern_aktionen(feld, _zeichen_bei(feld)) + _behaelter_aktionen(feld, _zeichen_bei(feld))


## Gegenstand auf dem Feld entfernen, oder einen Behälter als leer markieren: Der sieht dann wie Beute aus und hat
## nichts in sich. Jede Markierung ist eine eigene Kennung aus den Spieldaten, daher gibt es nur eine feste Anzahl.
func _behaelter_aktionen(feld: Vector2i, z: String) -> Array:
	var eintrag := GebaeudeBeute.eintrag_bei(_daten, feld)
	if not eintrag.is_empty():
		var art := "editor.aktion_leer_weg" if eintrag.get("leer", false) else "editor.aktion_beute_entfernen"
		return [_aktion(feld, "beute_entfernen", "", Texte.t(art))]
	if not GameData.DEKO_AUF_KACHEL.values().any(func(kacheln): return z in kacheln):
		return []
	var benutzt: Array = _daten.get("loot", []).map(func(l): return l.id)
	for id in GameData.ITEMS:
		var it: Dictionary = GameData.ITEMS[id]
		if it.kat == "deko" and not id in benutzt and z in GameData.DEKO_AUF_KACHEL.get(it.unter, []):
			return [_aktion(feld, "beute_setzen", id, Texte.t("editor.aktion_leer"), {"deko": true, "wert": 0, "erfolg": Texte.t("editor.leer_markiert")})]
	return [{"kind": "beute_setzen", "param": "", "name": Texte.t("editor.aktion_leer"), "sperre": true, "grund": Texte.t("editor.leer_aufgebraucht"), "hinweis": ""}]


## Führt die gewählte Aktion auf dem markierten Feld aus und zeigt danach den neuen Stand.
func _aktion_gewaehlt(nr: int) -> void:
	var a: Dictionary = _aktion_liste[nr]
	if a.kind == "treppe_entfernen":
		_treppe_klick(_markiert, false)
	else:
		_fuehre_aus(_markiert, a)
	_waehle(_markiert)


## Eine Kachel der Leiste ist gewählt (oder keine mehr): ab jetzt setzt der Klick in den Grundriss sie.
func _pinsel_gewaehlt(eintrag: Dictionary) -> void:
	_treppe_start = Vector2i(-1, -1)
	_eigenschaften.zeige_neu(eintrag.name if eintrag.get("kind", "") == "beute_setzen" else "")
	if eintrag.is_empty():
		_werkzeuge.waehle("auswahl")
		return
	_pinsel = eintrag
	_zuletzt = func() -> void: _palette.kachel(eintrag.kind, eintrag.param, eintrag.material, eintrag.quer).button_pressed = true
	_werkzeuge.pause()
	_ansicht.malen = eintrag.kind == "zeichen" and eintrag.param in ["W", "."]  # Wände und Boden zieht man
	_meldung.text = ""
	_zeige_vorschau(_ansicht.schwebt_ueber())


## Ein Werkzeug der oberen Leiste löst die Kachel ab: nie sind beide zugleich aktiv.
func _werkzeug_gewechselt(id: String) -> void:
	_pinsel = {}
	_treppe_start = Vector2i(-1, -1)
	_palette.abwaehlen()
	_eigenschaften.zeige_neu("")
	_ansicht.malen = id != "auswahl"
	if id != AUSWAHL:
		_zuletzt = _werkzeuge.waehle.bind(id)
	_meldung.text = ""
	_zeige_vorschau(_ansicht.schwebt_ueber())


func _klick(feld: Vector2i) -> void:
	if not _pinsel.is_empty():
		var vorher := _daten.duplicate(true)
		_setze_pinsel(feld)
		if _daten != vorher:
			_beende_nach_setzen()
	elif _werkzeuge.aktiv == AUSWAHL:
		_rechts.register.waehle("eigenschaften")  # wer ein Feld anklickt, will seine Eigenschaften sehen
	_waehle(feld)


## Ob nach einmaligem Setzen Schluss ist. Wände, Boden und Löschen zeichnet man, sie bleiben aktiv.
func _setzt_einmal() -> bool:
	if _pinsel.is_empty():
		return _werkzeuge.aktiv == "tuer"
	return not (_pinsel.kind == "zeichen" and _pinsel.param in ["W", "."])


## Nach einem Möbel, Gegenstand, Fenster oder einer Tür geht es zurück zur Auswahl; mit Umschalttaste nicht.
## Die Meldung zum Gesetzten bleibt stehen.
func _beende_nach_setzen() -> void:
	if not _setzt_einmal() or _ansicht.mit_umschalt:
		return
	var meldung := _meldung.text
	_werkzeuge.waehle(AUSWAHL)
	_meldung.text = meldung


func _strich_beginnt() -> void:
	_strich += 1
	_vor_strich = _daten.duplicate(true)


func _strich_endet() -> void:
	if _daten != _vor_strich:
		_beende_nach_setzen()
	_waehle(_markiert)
	_zeige_stand()


## Rechtsklick beendet jedes Werkzeug; in der Auswahl markiert er das Feld.
func _rechtsklick(feld: Vector2i) -> void:
	if not _pinsel.is_empty() or _werkzeuge.aktiv != AUSWAHL:
		_werkzeuge.waehle(AUSWAHL)
	elif feld != OHNE_FELD:
		_waehle(feld)


## Setzt die gewählte Kachel auf das Feld, oder nennt den Grund, warum sie dort nicht geht.
func _setze_pinsel(feld: Vector2i, schluessel := "") -> void:
	var zeichen := _zeichen_bei(feld)
	if _pinsel.kind == "zeichen" and zeichen == _pinsel.param:
		return
	var grund := EditorPalette.sperrgrund(_pinsel, zeichen, not GebaeudeBeute.eintrag_bei(_daten, feld).is_empty())
	if grund != "":
		_meldung.text = Texte.t(grund)
	elif _pinsel.kind == "treppe_start":
		_treppe_klick(feld, true)
	else:
		var a := _pinsel.duplicate()
		a["wert"] = int(_eigenschaften.wert_neu.value)
		_fuehre_aus(feld, a, schluessel)


## Vorschau am Mauszeiger und Statuszeile: was der nächste Klick auf diesem Feld tut. gezogen_von ist das Feld,
## von dem gerade etwas gezogen wird.
func _zeige_vorschau(feld: Vector2i, gezogen_von := OHNE_FELD) -> void:
	_ansicht.vorschau = {}
	_ansicht.queue_redraw()
	_ansicht.greifbar = _greifbare_felder()
	_zeige_modus()
	var zeichen := "" if feld == OHNE_FELD else _zeichen_bei(feld)
	if zeichen == "":
		var name := _aktiver_name()
		_status.text = Texte.t("editor.status_ohne_feld") if name == "" else _mit_ende(Texte.t("editor.status_kachel") % name)
		return
	var beute := not GebaeudeBeute.eintrag_bei(_daten, feld).is_empty()
	if not _pinsel.is_empty():
		_ansicht.vorschau = EditorVorschau.kachel(_pinsel, feld, zeichen, beute, _pruefe_vorschau)
		if _pinsel.kind == "deko":
			_ansicht.vorschau.groesse = GebaeudeDeko.groesse_bei(_daten, feld, _pinsel.param)
		_status.text = _mit_ende(_ansicht.vorschau.text)
	elif _werkzeuge.aktiv != AUSWAHL:
		_ansicht.vorschau = EditorVorschau.werkzeug(_befehl(_werkzeuge.aktiv, feld), feld, _pruefe_vorschau)
		_status.text = _mit_ende(_ansicht.vorschau.text)
	elif gezogen_von != OHNE_FELD and gezogen_von != feld and GebaeudeVerschieben.ist_verschiebbar(_daten, gezogen_von):
		var ziehen := {"kind": "verschieben", "name": "", "ziel": feld, "nur_beute": _ansicht.mit_umschalt}
		var felder := [] if _ansicht.mit_umschalt else GebaeudeVerschieben.flaeche(_daten, gezogen_von)
		_ansicht.vorschau = EditorVorschau.ziehen(ziehen, felder, gezogen_von, EditorBilder.zugeschnitten(_objekt_bild(gezogen_von)), _pruefe_vorschau)
		_status.text = _ansicht.vorschau.text
	else:
		var schluessel := "editor.status_auswahl"
		if GebaeudeVerschieben.ist_verschiebbar(_daten, feld):
			schluessel = "editor.status_auswahl_ziehen" if feld in _ansicht.greifbar else "editor.status_auswahl_erst"
		_status.text = Texte.t(schluessel)


## Ziehen verschiebt nur, was vorher angeklickt wurde; überall sonst bewegt es die Ansicht.
func _greifbare_felder() -> Array:
	if not _pinsel.is_empty() or _werkzeuge.aktiv != AUSWAHL or _markiert == OHNE_FELD:
		return []
	if not GebaeudeVerschieben.ist_verschiebbar(_daten, _markiert):
		return []
	var felder := GebaeudeVerschieben.flaeche(_daten, _markiert)
	return felder if _markiert in felder else felder + [_markiert]


## Das Werkzeug oder die Kachel, mit der ein Klick etwas verändert; "" in der Auswahl.
func _aktiver_name() -> String:
	if not _pinsel.is_empty():
		return _pinsel.name
	return "" if _werkzeuge.aktiv == AUSWAHL else Texte.t("editor.werkzeug_%s" % _werkzeuge.aktiv)


func _zeige_modus() -> void:
	_modus.zeige(_aktiver_name(), _setzt_einmal())


func _mit_ende(satz: String) -> String:
	return Texte.t("editor.status_ende") % satz


## Probe für die Vorschau. Treppen entstehen erst mit der zweiten Stufe und werden dann probeweise verbunden.
func _pruefe_vorschau(feld: Vector2i, a: Dictionary) -> Dictionary:
	if a.kind != "treppe_start":
		var probe := a.duplicate()
		if a.kind == "beute_setzen":
			probe["wert"] = int(_eigenschaften.wert_neu.value)
		return _pruefe_aktion(feld, probe)
	var fehler := "" if _treppe_start.x < 0 else GebaeudeTreppe.verbinde(EditorVerlauf.kopie(_daten), _treppe_start, feld)
	return {"sperre": fehler != "", "grund": "" if fehler == "" else Texte.t(fehler), "hinweis": ""}


## Auswahl: Das Feld wird markiert und seine Eigenschaften stehen rechts.
func _waehle(feld: Vector2i) -> void:
	_markiert = feld
	_aktion_liste = _feld_aktionen(feld)
	_ansicht.auswahl = feld
	_zeige_vorschau(_ansicht.schwebt_ueber())
	if feld == OHNE_FELD:
		_eigenschaften.zeige_nichts()
		return
	var beute := GebaeudeBeute.eintrag_bei(_daten, feld)
	var euro := -1 if beute.is_empty() or beute.get("leer", false) else int(beute.value)
	_eigenschaften.zeige_feld(_objekt_name(feld), _beschreibe_feld(feld), _objekt_bild(feld), euro, _aktion_liste)


## Name des Stücks auf dem Feld: der Gegenstand, sonst Tür oder Fenster mit ihrer Art, sonst das Feld selbst.
func _objekt_name(feld: Vector2i) -> String:
	var beute := GebaeudeBeute.eintrag_bei(_daten, feld)
	var z := _zeichen_bei(feld)
	if beute.get("leer", false):
		return Texte.t("editor.name_leer") % _feldart(z)
	if not beute.is_empty():
		return Texte.t(str(beute.get("name", GameData.ITEMS.get(beute.id, {}).get("name", beute.id))))
	if z == "D":
		var art := "editor.kachel_aussentuer" if GebaeudeEingang.ist_eingang(_daten, feld) else "editor.kachel_innentuer"
		return Texte.t(art) % Texte.t("editor.material_%s" % _material_bei(feld))
	if z == "F" and GebaeudeFenster.ist_sicher(_daten, feld):
		return Texte.t("editor.kachel_fenster_sicher")
	var deko := GebaeudeDeko.eintrag_bei(_daten, feld)
	if not deko.is_empty() and (z == GebaeudeMoebel.FREI or GebaeudeDeko.ist_auflage(deko)):
		return Texte.t("deko.%s" % deko.kind)
	return _feldart(z)


## Bild zum Stück auf dem Feld: beim Gegenstand das seiner Kachel, sonst Tür, Fenster, Wand oder Möbel.
func _objekt_bild(feld: Vector2i) -> String:
	var beute := GebaeudeBeute.eintrag_bei(_daten, feld)
	if not beute.is_empty() and not beute.get("leer", false):
		var kachel := _palette.kachel("beute_setzen", beute.id)
		return "" if kachel == null else str(kachel.get_meta("eintrag").bild)
	match _zeichen_bei(feld):
		"D":
			return "res://assets/objekte/zustand/2d/%s_zu.png" % ("stahltuer" if _material_bei(feld) == "stahl" else "tuer")
		"F":
			return "res://assets/objekte/zustand/2d/fenster_intakt.png"
		"W":
			return GameData.WAND_BILD
	var deko := GebaeudeDeko.eintrag_bei(_daten, feld)
	if not deko.is_empty() and (_zeichen_bei(feld) == GebaeudeMoebel.FREI or GebaeudeDeko.ist_auflage(deko)):
		return GameData.MOEBEL_BILD[deko.kind].sued
	return EditorBilder.pfad(_zeichen_bei(feld))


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
		if Sim._v2i(l.pos) != feld:
			continue
		if l.get("leer", false):
			text += Texte.t("editor.info_leer")
		else:
			text += Texte.t("editor.info_beute") % Texte.t(str(l.get("name", GameData.ITEMS.get(l.id, {}).get("name", l.id))))
			text += " (%s)" % GameData.wert_text(int(l.value), 2)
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


## Theken stehen im Spiel als ein Stück über die ganze Reihe: je zusammenhängender Reihe ein Eintrag.
func _theken(karte: Array) -> Array:
	var reihen := []
	var sb := Sim.SUB
	for reihe in GebaeudeDatei.reihen(karte, "H"):
		var rechteck := [reihe.position.x * sb, reihe.position.y * sb, reihe.end.x * sb, reihe.end.y * sb]
		reihen.append({"code": "H", "pos": [reihe.position.x, reihe.position.y], "breite": reihe.size.x, "tiefe": reihe.size.y,
			"blick": ExecWelt.theken_blick(_daten, rechteck)})
	return reihen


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


# Ändern des vorhandenen Stücks: Treppe entfernen, Möbel drehen und entfernen, Fenster- und Türschalter, Feld löschen.
func _aendern_aktionen(feld: Vector2i, z: String) -> Array:
	var aendern := []
	if z == "T":
		aendern.append(_aktion(feld, "treppe_entfernen", "", Texte.t("editor.aktion_treppe_entfernen")))
	if not GebaeudeDeko.eintrag_bei(_daten, feld).is_empty():
		aendern.append(_aktion(feld, "deko_drehen", "", Texte.t("editor.aktion_deko_drehen")))
		aendern.append(_aktion(feld, "deko_entfernen", "", Texte.t("editor.aktion_deko_entfernen")))
	if z in GebaeudeMoebel.CODES:
		aendern.append(_aktion(feld, "moebel_drehen", "", Texte.t("editor.aktion_moebel_drehen")))
	if z in GebaeudeMoebel.CODES + GebaeudeMoebel.BEDIENSTELLEN:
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


## Das Material der Tür an diesem Feld. Türen ohne Angabe sind aus Holz.
func _material_bei(feld: Vector2i) -> String:
	for t in _daten.get("doors", []):
		if Sim._v2i(t.pos) == feld:
			return str(t.get("kind", "holz"))
	return "holz"


## Eine Aktion mit ihrer Prüfung. Treppen werden nicht vorab geprüft, weil sie erst beim zweiten Klick entstehen.
func _aktion(feld: Vector2i, kind: String, param: String, name: String, zusatz: Dictionary = {}) -> Dictionary:
	var a := {"kind": kind, "param": param, "name": name, "sperre": false, "grund": "", "hinweis": ""}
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
		"deko", "deko_entfernen", "deko_drehen":
			return GebaeudeDeko.wende_an(d, feld, a)
		"moebel_entfernen":
			return GebaeudeMoebel.entferne(d, feld)
		"verschieben":
			return GebaeudeVerschieben.verschiebe(d, feld, a.ziel, a.nur_beute)
		"moebel_drehen":
			return _drehe_moebel(d, feld)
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


## Die Drehung beginnt bei der angezeigten Richtung, nicht bei Süd.
func _drehe_moebel(d: Dictionary, feld: Vector2i) -> String:
	var gedreht := GebaeudeMoebel.objekt_bei(d, feld)
	if not gedreht.is_empty() and not gedreht.has("blick"):
		gedreht["blick"] = _blick_von(gedreht)
	return GebaeudeMoebel.drehe(d, feld)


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


## Die vier Flächen des Gebäudes als Kacheln in der Leiste.
func _baue_flaechen(zeilen: VBoxContainer) -> void:
	for rolle in GebaeudeOberflaeche.ROLLEN:
		var frage := Label.new()
		frage.text = Texte.t("editor.flaeche_" + rolle)
		frage.autowrap_mode = TextServer.AUTOWRAP_WORD
		zeilen.add_child(frage)
		var gruppe := ButtonGroup.new()
		var galerie := GridContainer.new()
		galerie.columns = 2
		for id in GebaeudeOberflaeche.auswahl(rolle):
			var knopf := EditorPalette.bildkachel(Texte.t("oberflaeche." + id), _flaechen_bild(id))
			knopf.button_group = gruppe
			knopf.set_meta("id", id)
			knopf.tooltip_text = Texte.t("editor.tipp_flaeche")
			knopf.pressed.connect(_setze_flaeche.bind(rolle, id))
			galerie.add_child(knopf)
		zeilen.add_child(galerie)
		_flaechen[rolle] = gruppe


## Vorschaubild einer Kachel aus assets/tiles. Ohne Datei bleibt die Kachel ohne Bild.
func _flaechen_bild(id: String) -> Texture2D:
	var pfad := "res://assets/tiles/%s.png" % GameData.OBERFLAECHEN[id].datei
	return load(pfad) if ResourceLoader.exists(pfad) else null


## Markiert je Fläche die Kachel, die im Spiel gilt: die gewählte, sonst die Vorgabe. Der Vorplatz hat keine eigene
## Vorgabe (er zeigt dann den Boden des Hauses), dort ist ohne Angabe nichts markiert.
func _zeige_flaechen() -> void:
	var angaben: Dictionary = _daten.get("oberflaeche", {})
	for rolle in _flaechen:
		var wert := str(angaben.get(rolle, GameData.OBERFLAECHE_STANDARD.get(rolle, "")))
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
	_waehle(_markiert)  # rechts sollen die Eigenschaften des neuen Stands stehen


func _wiederholen() -> void:
	if not _verlauf.kann_wiederholen():
		_meldung.text = Texte.t("editor.nichts_wiederholen")
		return
	_daten = _verlauf.wiederholen(_daten)
	_zeige_etage(_etage)
	_zeige_flaechen()
	_zeige_stand()
	_waehle(_markiert)


## Ein Feld eines Strichs: tut, was das Werkzeug dort tun kann. Felder ohne Wirkung bleiben unberührt.
func _male(feld: Vector2i) -> void:
	_markiert = feld
	_ansicht.auswahl = feld
	_ansicht.vorschau = {}
	if _pinsel.is_empty():
		_wirke(_werkzeuge.aktiv, feld, "strich:%d" % _strich)
	else:
		_setze_pinsel(feld, "strich:%d" % _strich)
	_ansicht.queue_redraw()


func _wirke(werkzeug: String, feld: Vector2i, schluessel := "") -> void:
	var befehl := _befehl(werkzeug, feld)
	if befehl.is_empty():
		return
	if befehl.kind == "treppe_entfernen":
		_treppe_klick(feld, false)
	else:
		_fuehre_aus(feld, befehl, schluessel)


## Was das Werkzeug auf diesem Feld tut. Löschen nimmt auf freiem Boden auch das Zierstück weg.
func _befehl(werkzeug: String, feld: Vector2i) -> Dictionary:
	var beute := not GebaeudeBeute.eintrag_bei(_daten, feld).is_empty()
	var befehl := EditorWerkzeuge.befehl(werkzeug, _zeichen_bei(feld), beute)
	if befehl.is_empty() and werkzeug == "loeschen" and not GebaeudeDeko.eintrag_bei(_daten, feld).is_empty():
		return {"kind": "deko_entfernen", "param": "", "name": Texte.t("editor.aktion_deko_entfernen")}
	return befehl


## Leertaste wechselt zwischen Auswahl und dem zuletzt benutzten Werkzeug.
func _leertaste() -> void:
	get_viewport().gui_release_focus()  # sonst drückt die Taste den zuletzt angeklickten Knopf
	if not _pinsel.is_empty() or _werkzeuge.aktiv != AUSWAHL:
		_werkzeuge.waehle(AUSWAHL)
	elif _zuletzt.is_valid():
		_zuletzt.call()
	get_viewport().set_input_as_handled()


## Escape hebt Werkzeug und Auswahl auf, Entf entfernt. Strg+S speichert, Strg+Z nimmt zurück, Strg+Y oder Strg+Umschalt+Z wiederholt.
## Esc führt immer zu „Auswahl“, auch wenn gerade ein Wertfeld die Eingabe hat.
func _input(event: InputEvent) -> void:
	var taste := event as InputEventKey
	if taste == null or not taste.pressed:
		return
	var tippt := get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit
	if taste.keycode == KEY_SPACE and not taste.echo and not taste.ctrl_pressed and not tippt:
		_leertaste()
		return
	if taste.keycode != KEY_ESCAPE:
		return
	get_viewport().gui_release_focus()
	_werkzeuge.waehle("auswahl")
	_waehle(OHNE_FELD)
	get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	var taste := event as InputEventKey
	if taste == null or not taste.pressed:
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
	_rechts.zeige("befunde")
	var befunde := _aktualisiere_befunde()
	var fehler := Regeln.harte(befunde).size()
	_meldung.text = Texte.t("regel.ok") if befunde.is_empty() else Texte.t("regel.anzahl") % [fehler, befunde.size() - fehler]


func _aktualisiere_befunde() -> Array:
	_befunde_veraltet = false
	var befunde := Regeln.pruefe(_zid, _daten)
	_befunde.zeige(befunde, _daten.get("floors", []))
	_rechts.setze_titel("befunde", Texte.t("editor.befunde_titel") % befunde.size())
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
	_eigenschaften.uebernimm()  # Strg+S: ein getippter Wert ohne Eingabetaste zählt mit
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
