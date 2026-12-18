extends Control
## Gebäude-Editor: Eigenständige Szene, die dieselben Gebäudedateien wie das Spiel bearbeitet.
## Starten: godot --path godot res://scenes/editor/gebaeude_editor.tscn
## Bedienung: Ein Klick auf ein Feld wählt es aus und zeigt, was dort liegt. Rechtsklick öffnet das Menü mit den
## Aktionen für dieses Feld. Nicht mögliche Aktionen sind ausgegraut, mit Grund. Die Werkzeuge in der Leiste malen
## über mehrere Felder. Jede Änderung wird vor dem Ausführen geprüft (docs/RAUMREGELN.md, Abschnitt 7a).

const AUSWAHL := "auswahl"
const MAL_WERKZEUGE := ["wand", "boden", "tuer", "fenster"]
const OHNE_FELD := Vector2i(-1, -1)
## Die Werkzeuge der Ziffern 0 bis 8 in der Reihenfolge der Leiste.
const TASTEN_WERKZEUGE := [AUSWAHL, "wand", "boden", "tuer", "fenster", "fenster_sicher", "treppe", "moebel", "fluchtwagen"]
## Alle Zeichen der Karte, in der Reihenfolge der Legende: Umgebung, Bauteile, Bedienstellen, Einrichtung.
const LEGENDE_ZEICHEN := [".", "o", "W", "D", "F", "T", "H", "K", "C", "S"]
const FARBE_OK := Color(0.3, 0.9, 0.4)
const FARBE_HINWEIS := Color(1.0, 0.85, 0.2)
const FARBE_SPERRE := Color(0.95, 0.25, 0.25)

var _auswahl: OptionButton
var _ansicht: GrundrissAnsicht
var _meldung: Label
var _info: Label
var _hinweis: Label
var _werkzeug: OptionButton
var _aktionsleiste: HFlowContainer
var _zid := ""
var _daten := {}
var _etage := 0
var _rand: Array[SpinBox] = []
var _verlauf := EditorVerlauf.new()
var _treppe_start := Vector2i(-1, -1)
var _moebel_code: OptionButton
var _beute_wahl: OptionButton
var _beute_wert: SpinBox
var _markiert := OHNE_FELD
var _neu_dialog: AcceptDialog
var _legende: HFlowContainer
var _neu_id: LineEdit
var _neu_breite: SpinBox
var _neu_hoehe: SpinBox
var _neu_etagen: SpinBox
var _neu_fehler: Label
var _etagen_knoepfe: HBoxContainer


func _ready() -> void:
	var kopf := HBoxContainer.new()
	add_child(kopf)
	_auswahl = OptionButton.new()
	_auswahl.tooltip_text = Texte.t("editor.tipp_gebaeude")
	_fuelle_auswahl()
	_auswahl.item_selected.connect(func(i: int): _lade(_auswahl.get_item_text(i)))
	kopf.add_child(_auswahl)
	_etagen_knoepfe = HBoxContainer.new()
	kopf.add_child(_etagen_knoepfe)
	_werkzeug = OptionButton.new()
	_werkzeug.add_item(Texte.t("editor.kopf_werkzeug"))
	_werkzeug.set_item_disabled(0, true)
	for w in [["editor.auswahl", AUSWAHL], ["editor.wand", "wand"], ["editor.boden", "boden"], ["editor.tuer", "tuer"], ["editor.fenster", "fenster"], ["editor.fenster_sicher", "fenster_sicher"], ["editor.treppe", "treppe"], ["editor.moebel", "moebel"], ["editor.fluchtwagen", "fluchtwagen"], ["editor.beute", "beute"]]:
		_werkzeug.add_item(Texte.t(w[0]))
		_werkzeug.set_item_metadata(_werkzeug.item_count - 1, w[1])
	_werkzeug.select(0)
	_werkzeug.tooltip_text = Texte.t("editor.tipp_werkzeug")
	_werkzeug.item_selected.connect(func(_i: int): _vorschau_leeren())
	kopf.add_child(_werkzeug)
	_moebel_code = OptionButton.new()
	_moebel_code.add_item(Texte.t("editor.kopf_moebel"))
	_moebel_code.set_item_disabled(0, true)
	for code in GebaeudeMoebel.CODES:
		_moebel_code.add_item("%s %s" % [code, Texte.t("moebel.%s" % code.to_lower())])
		_moebel_code.set_item_metadata(_moebel_code.item_count - 1, code)
	_moebel_code.select(0)
	kopf.add_child(_moebel_code)
	_beute_wahl = OptionButton.new()
	_beute_wahl.add_item(Texte.t("editor.kopf_beute"))
	_beute_wahl.set_item_disabled(0, true)
	for id in GameData.ITEMS:
		_beute_wahl.add_item(Texte.t(GameData.ITEMS[id].name))
		_beute_wahl.set_item_metadata(_beute_wahl.item_count - 1, id)
	_beute_wahl.select(0)
	_beute_wahl.tooltip_text = Texte.t("editor.tipp_beute")
	kopf.add_child(_beute_wahl)
	_beute_wert = SpinBox.new()
	_beute_wert.max_value = 100000000
	_beute_wert.step = 100
	_beute_wert.value = 1000
	_beute_wert.tooltip_text = Texte.t("editor.tipp_beute_wert")
	kopf.add_child(_beute_wert)
	var speichern := Button.new()
	speichern.text = Texte.t("editor.speichern")
	speichern.pressed.connect(_speichern)
	speichern.tooltip_text = Texte.t("editor.tipp_speichern")
	kopf.add_child(speichern)
	var neu := Button.new()
	neu.text = Texte.t("editor.neu")
	neu.pressed.connect(_neu_oeffnen)
	neu.tooltip_text = Texte.t("editor.tipp_neu")
	kopf.add_child(neu)
	_baue_neu_dialog()
	_baue_legende()
	var pruefen := Button.new()
	pruefen.text = Texte.t("editor.pruefen")
	pruefen.pressed.connect(_pruefen)
	pruefen.tooltip_text = Texte.t("editor.tipp_pruefen")
	kopf.add_child(pruefen)
	for verlauf in [["editor.rueckgaengig", _rueckgaengig, "editor.tipp_rueckgaengig"], ["editor.wiederholen", _wiederholen, "editor.tipp_wiederholen"]]:
		var knopf := Button.new()
		knopf.text = Texte.t(verlauf[0])
		knopf.pressed.connect(verlauf[1])
		knopf.tooltip_text = Texte.t(verlauf[2])
		kopf.add_child(knopf)
	_meldung = Label.new()
	kopf.add_child(_meldung)
	var rand := HBoxContainer.new()
	rand.position = Vector2(0, 36)
	add_child(rand)
	for seite in ["editor.links", "editor.oben", "editor.rechts", "editor.unten"]:
		var beschriftung := Label.new()
		beschriftung.text = Texte.t(seite)
		rand.add_child(beschriftung)
		var feld := SpinBox.new()
		feld.min_value = -20
		feld.max_value = 20
		_rand.append(feld)
		rand.add_child(feld)
	var anwenden := Button.new()
	anwenden.text = Texte.t("editor.grundflaeche")
	anwenden.pressed.connect(_grundflaeche_anwenden)
	rand.add_child(anwenden)
	var zeile_info := HBoxContainer.new()
	zeile_info.position = Vector2(0, 62)
	add_child(zeile_info)
	_info = Label.new()
	zeile_info.add_child(_info)
	_hinweis = Label.new()
	zeile_info.add_child(_hinweis)
	var spalte := VBoxContainer.new()
	spalte.position = Vector2(0, 92)
	add_child(spalte)
	_aktionsleiste = HFlowContainer.new()
	spalte.add_child(_aktionsleiste)
	_ansicht = GrundrissAnsicht.new()
	_ansicht.feld_geklickt.connect(_klick)
	_ansicht.beschreibe = _beschreibe_feld
	_ansicht.feld_bewegt.connect(_vorschau_bei)
	spalte.add_child(_ansicht)
	# Beim Start steht die Überschrift in der Auswahl, angezeigt wird trotzdem das erste Gebäude.
	if _auswahl.item_count > 1:
		_lade(_auswahl.get_item_metadata(1))


## Alle Gebäudedateien. Fehlt der Ordner neben der EXE, gelten die mitgelieferten Dateien.
## Die Auswahl beginnt mit einer Überschrift, die nicht gewählt werden kann. So zeigt sie nichts vor.
func _fuelle_auswahl() -> void:
	_auswahl.clear()
	_auswahl.add_item(Texte.t("editor.kopf_gebaeude"))
	_auswahl.set_item_disabled(0, true)
	for zid in _gebaeude_ids():
		_auswahl.add_item(zid)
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
	var leiste := PanelContainer.new()
	leiste.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(leiste)
	_legende = HFlowContainer.new()
	leiste.add_child(_legende)
	var zeichen := LEGENDE_ZEICHEN + GebaeudeMoebel.CODES
	zeichen.sort_custom(func(a: String, b: String): return _feldart(a).nocasecmp_to(_feldart(b)) < 0)
	for z in zeichen:
		var eintrag := HBoxContainer.new()
		var farbfeld := ColorRect.new()
		farbfeld.custom_minimum_size = Vector2(14, 14)
		farbfeld.color = GrundrissAnsicht.FARBEN.get(z, GrundrissAnsicht.MOEBEL_FARBE)
		eintrag.add_child(farbfeld)
		var bedeutung := Label.new()
		bedeutung.text = " %s  %s   " % [z, _feldart(z)]
		eintrag.add_child(bedeutung)
		_legende.add_child(eintrag)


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
	_meldung.text = Texte.t("editor.neu_angelegt") % zid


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
	_waehle(OHNE_FELD)
	_vorschau_leeren()
	_baue_etagen_knoepfe()
	_zeige_etage(0)
	_meldung.text = Texte.t("editor.geladen") % zid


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
		_ansicht.custom_minimum_size = Vector2.ZERO
		_ansicht.queue_redraw()
		return
	_ansicht.zeilen = karte
	_ansicht.von = 0
	_ansicht.bis = karte.size()
	if not etagen.is_empty():
		_ansicht.von = int(etagen[nr].rows[0])
		_ansicht.bis = int(etagen[nr].rows[1])
	_ansicht.custom_minimum_size = Vector2(karte[0].length() * GrundrissAnsicht.FELD, (_ansicht.bis - _ansicht.von) * GrundrissAnsicht.FELD) if karte.size() > 0 else Vector2.ZERO
	_ansicht.queue_redraw()


## Solange keine Überschrift durch ein Werkzeug ersetzt ist, gilt die Auswahl.
func _werkzeug_wahl() -> String:
	var werk: Variant = _werkzeug.get_item_metadata(_werkzeug.selected)
	return AUSWAHL if werk == null else String(werk)


func _klick(feld: Vector2i, links: bool) -> void:
	var werk := _werkzeug_wahl()
	if werk == AUSWAHL:
		_waehle(feld)
		return
	if werk == "treppe":
		_treppe_klick(feld, links)
		return
	if werk == "moebel":
		if links:
			var code: Variant = _moebel_code.get_item_metadata(_moebel_code.selected)
			if code == null:
				_meldung.text = Texte.t("editor.waehle_moebel")
			else:
				_fuehre_aus(feld, _aktion("moebel", code, Texte.t("editor.moebel")))
		else:
			_fuehre_aus(feld, _aktion("moebel_entfernen", "", Texte.t("editor.aktion_moebel_entfernen")))
		return
	if werk == "beute":
		if links:
			var setzen := _beute_setzen_aktion()
			if setzen.is_empty():
				_meldung.text = Texte.t("editor.waehle_beute")
			else:
				_fuehre_aus(feld, setzen)
		else:
			_fuehre_aus(feld, _aktion("beute_entfernen", "", Texte.t("editor.aktion_beute_entfernen")))
		return
	if werk == "fenster_sicher" and links:
		_fuehre_aus(feld, _aktion("fenster_sicher" if _zeichen_bei(feld) == "W" else "schalter", "", Texte.t("editor.fenster_sicher")))
		return
	if werk == "fluchtwagen" and links:
		_fuehre_aus(feld, _aktion("fluchtwagen", "", Texte.t("editor.fluchtwagen")))
		return
	if not links:
		werk = "boden"
	var alt := _zeichen_bei(feld)
	var neu := _neues_zeichen(alt, werk)
	if neu != alt:
		_fuehre_aus(feld, _aktion("zeichen", neu, Texte.t("editor.%s" % werk)))


## Die möglichen Aktionen des markierten Feldes als Knöpfe. Nicht mögliche sind ausgegraut, mit Grund im Hinweis.
func _zeige_aktionen(feld: Vector2i) -> void:
	for knopf in _aktionsleiste.get_children():
		knopf.queue_free()
	if feld == OHNE_FELD:
		return
	for a in _aktionen(feld):
		var knopf := Button.new()
		knopf.text = a.name
		knopf.disabled = a.sperre
		knopf.tooltip_text = a.grund if a.sperre else a.hinweis
		knopf.pressed.connect(func(): _fuehre_aus(feld, a); _waehle(feld))
		_aktionsleiste.add_child(knopf)


## Auswahl: Das Feld wird markiert und sein Inhalt steht in der Infozeile.
func _waehle(feld: Vector2i) -> void:
	_markiert = feld
	_zeige_aktionen(feld)
	_ansicht.auswahl = feld
	_ansicht.queue_redraw()
	_info.text = _beschreibe_feld(feld) if feld != OHNE_FELD else ""


func _beschreibe_feld(feld: Vector2i) -> String:
	var z := _zeichen_bei(feld)
	if z == "":
		return ""
	var text := Texte.t("editor.info") % [feld.x, feld.y, _feldart(z)]
	for l in _daten.get("loot", []):
		if Sim._v2i(l.pos) == feld:
			text += Texte.t("editor.info_beute") % Texte.t(str(l.get("name", GameData.ITEMS.get(l.id, {}).get("name", l.id))))
			if l.get("leer", false):
				text += Texte.t("editor.info_leer")
	for id in _daten.get("points", {}):
		if Sim._v2i(_daten.points[id]) == feld:
			text += Texte.t("editor.info_punkt") % id
	return text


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
	var kandidaten := []
	if z == "." or z == "o":
		kandidaten.append(_aktion("zeichen", "W", Texte.t("editor.aktion_wand")))
	if z == "W":
		kandidaten.append(_aktion("zeichen", "D", Texte.t("editor.aktion_tuer")))
		kandidaten.append(_aktion("eingang_setzen", "", Texte.t("editor.aktion_eingang_neu")))
		kandidaten.append(_aktion("zeichen", "F", Texte.t("editor.aktion_fenster")))
		kandidaten.append(_aktion("fenster_sicher", "", Texte.t("editor.aktion_fenster_sicher")))
	if z == "W" or z == "D" or z == "F":
		kandidaten.append(_aktion("zeichen", ".", Texte.t("editor.aktion_loeschen") % (Texte.t("editor.feld_aussentuer") if GebaeudeEingang.ist_eingang(_daten, feld) else _feldart(z))))
	if z == "F":
		var sicher := GebaeudeFenster.ist_sicher(_daten, feld)
		kandidaten.append(_aktion("schalter", "", Texte.t("editor.aktion_schalter") % Texte.t("fenster.sicher_nein" if sicher else "fenster.sicher_ja")))
	if z == ".":
		var code: Variant = _moebel_code.get_item_metadata(_moebel_code.selected)
		var name := Texte.t("editor.aktion_moebel_kopf") if code == null else Texte.t("editor.aktion_moebel") % Texte.t("moebel.%s" % String(code).to_lower())
		kandidaten.append(_aktion("moebel", "" if code == null else String(code), name))
	if z == "o":
		kandidaten.append(_aktion("fluchtwagen", "", Texte.t("editor.aktion_fluchtwagen")))
	if z in GebaeudeMoebel.CODES:
		kandidaten.append(_aktion("moebel_entfernen", "", Texte.t("editor.aktion_moebel_entfernen")))
	if z == "D":
		if GebaeudeEingang.ist_eingang(_daten, feld):
			kandidaten.append(_aktion("eingang_aufheben", "", Texte.t("editor.aktion_eingang_aufheben")))
		else:
			kandidaten.append(_aktion("eingang", "", Texte.t("editor.aktion_eingang")))
	if z != "" and not z in GebaeudeBeute.OHNE_BEUTE:
		var eintrag := GebaeudeBeute.eintrag_bei(_daten, feld)
		if eintrag.is_empty():
			var setzen := _beute_setzen_aktion()
			if not setzen.is_empty():
				kandidaten.append(setzen)
		else:
			kandidaten.append(_aktion("beute_entfernen", "", Texte.t("editor.aktion_beute_entfernen")))
			kandidaten.append(_aktion("beute_leer", "", Texte.t("editor.aktion_leer_aus" if eintrag.get("leer", false) else "editor.aktion_leer_an")))
	return kandidaten.map(func(a: Dictionary) -> Dictionary: return _mit_pruefung(feld, a))


func _aktion(kind: String, param: String, name: String) -> Dictionary:
	return {"kind": kind, "param": param, "name": name}


## Beute setzen mit der Art und dem Wert, die im Kopf gewählt sind.
## Leer, solange im Kopf keine Beuteart gewählt ist.
func _beute_setzen_aktion() -> Dictionary:
	var gewaehlt: Variant = _beute_wahl.get_item_metadata(_beute_wahl.selected)
	if gewaehlt == null:
		return {}
	var id := String(gewaehlt)
	return {"kind": "beute_setzen", "param": id, "wert": int(_beute_wert.value), "name": Texte.t("editor.aktion_beute") % Texte.t(GameData.ITEMS[id].name)}


func _mit_pruefung(feld: Vector2i, a: Dictionary) -> Dictionary:
	a.merge(_pruefe_aktion(feld, a))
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


## Führt eine Aktion aus, wenn sie nicht verboten ist. Die Änderung landet im Verlauf (Rückgängig).
func _fuehre_aus(feld: Vector2i, a: Dictionary) -> void:
	var pruefung := _pruefe_aktion(feld, a)
	if pruefung.sperre:
		_meldung.text = pruefung.grund
		return
	var neu := EditorVerlauf.kopie(_daten)
	_wende_an(neu, feld, a)
	_verlauf.merken(EditorVerlauf.kopie(_daten))
	_daten = neu
	_zeige_etage(_etage)
	_meldung.text = Texte.t("editor.hinweis") % [a.name, pruefung.hinweis] if pruefung.hinweis != "" else a.name


## Ändert die Daten einer Kopie. Liefert "" bei Erfolg, sonst einen Textschlüssel.
func _wende_an(d: Dictionary, feld: Vector2i, a: Dictionary) -> String:
	match a.kind:
		"zeichen":
			var alt := _zeichen_in(d, feld)
			if alt == a.param:
				return "editor.keine_aenderung"
			_setze_zeichen(d, feld, a.param)
			_tuer_liste_anpassen(d, feld, alt, a.param)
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
			if a.param == "":
				return "editor.waehle_moebel"
			return GebaeudeMoebel.setze(d, feld, a.param)
		"moebel_entfernen":
			return GebaeudeMoebel.entferne(d, feld)
		"fluchtwagen":
			return GebaeudeFluchtwagen.setze(d, feld)
		"beute_setzen":
			return GebaeudeBeute.setze(d, feld, _zeichen_in(d, feld), a.param, int(a.get("wert", 0)))
		"beute_entfernen":
			return GebaeudeBeute.entferne(d, feld)
		"beute_leer":
			return GebaeudeBeute.leer_umschalten(d, feld)
		"eingang":
			return GebaeudeEingang.setze(d, feld)
		"eingang_setzen":
			var fehler := GebaeudeEingang.setze(d, feld)
			if fehler != "":
				return fehler
			_setze_zeichen(d, feld, "D")
			_tuer_liste_anpassen(d, feld, "W", "D")
			return ""
		"eingang_aufheben":
			return GebaeudeEingang.aufheben(d)
	return "editor.keine_aenderung"


## Vorschau beim Überfahren: Mit einem Malwerkzeug zeigt der Rahmen, ob die Änderung auf diesem Feld passt.
func _vorschau_bei(feld: Vector2i) -> void:
	var werk := _werkzeug_wahl()
	if not werk in MAL_WERKZEUGE:
		_vorschau_leeren()
		return
	var alt := _zeichen_bei(feld)
	var neu := _neues_zeichen(alt, werk)
	if neu == alt:
		_vorschau_leeren()
		return
	var p := _pruefe_aktion(feld, {"kind": "zeichen", "param": neu})
	_ansicht.vorschau = feld
	_ansicht.vorschau_farbe = FARBE_SPERRE if p.sperre else (FARBE_HINWEIS if p.hinweis != "" else FARBE_OK)
	_ansicht.queue_redraw()
	if p.sperre:
		_hinweis.text = Texte.t("editor.vorschau_sperre") % p.grund
	elif p.hinweis != "":
		_hinweis.text = Texte.t("editor.vorschau_hinweis") % p.hinweis
	else:
		_hinweis.text = Texte.t("editor.vorschau_ok")


func _vorschau_leeren() -> void:
	_ansicht.vorschau = OHNE_FELD
	_ansicht.queue_redraw()
	_hinweis.text = ""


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
	_meldung.text = Texte.t("editor.treppe_verbunden")


## Welches Zeichen ein Feld nach dem Werkzeug bekommt. Möbel werden nicht überschrieben.
func _neues_zeichen(alt: String, werk: String) -> String:
	match werk:
		"wand":
			return "W" if alt in [".", "o"] else alt
		"boden":
			return "." if alt in ["W", "D", "F"] else alt
		"tuer":
			if alt == "W": return "D"
			if alt == "D": return "W"
		"fenster":
			if alt == "W": return "F"
			if alt == "F": return "W"
	return alt


## Türen und Fenster stehen zusätzlich in der Türliste. Entstehen oder verschwinden sie, wird die Liste angepasst.
func _tuer_liste_anpassen(d: Dictionary, feld: Vector2i, alt: String, neu: String) -> void:
	var liste: Array = d.get("doors", [])
	if neu == "D":
		liste.append({"cplx": 35, "id": "tuer_%d_%d" % [feld.x, feld.y], "locked": true, "pos": [feld.x, feld.y], "res": 30, "stil": "haus"})
	elif neu == "F":
		liste.append({"cplx": 15, "id": "fenster_%d_%d" % [feld.x, feld.y], "kind": "glas", "locked": true, "pos": [feld.x, feld.y], "res": 15, "sicher": false})
	elif alt == "D" or alt == "F":
		for i in range(liste.size() - 1, -1, -1):
			if Sim._v2i(liste[i].pos) == feld:
				liste.remove_at(i)
	d["doors"] = liste


## Grundfläche um die eingetragenen Felder je Seite ändern. Bei Fehler bleibt die Datei unverändert.
func _grundflaeche_anwenden() -> void:
	var vorher := EditorVerlauf.kopie(_daten)
	var fehler := GebaeudeGroesse.aendere(_daten, int(_rand[0].value), int(_rand[1].value), int(_rand[2].value), int(_rand[3].value))
	if fehler != "":
		_meldung.text = Texte.t(fehler)
		return
	_verlauf.merken(vorher)
	_zeige_etage(_etage)
	_meldung.text = Texte.t("editor.grundflaeche_neu")


func _rueckgaengig() -> void:
	if not _verlauf.kann_zurueck():
		_meldung.text = Texte.t("editor.nichts_rueckgaengig")
		return
	_daten = _verlauf.rueckgaengig(_daten)
	_zeige_etage(_etage)


func _wiederholen() -> void:
	if not _verlauf.kann_wiederholen():
		_meldung.text = Texte.t("editor.nichts_wiederholen")
		return
	_daten = _verlauf.wiederholen(_daten)
	_zeige_etage(_etage)


## Escape hebt die Auswahl auf. Strg+Z nimmt zurück, Strg+Y oder Strg+Umschalt+Z wiederholt.
func _unhandled_key_input(event: InputEvent) -> void:
	var taste := event as InputEventKey
	if taste == null or not taste.pressed:
		return
	if taste.keycode == KEY_ESCAPE:
		_waehle(OHNE_FELD)
		return
	## Die Ziffern 0 bis 8 wählen die Werkzeuge der Leiste in ihrer Reihenfolge (0 ist die Auswahl).
	if not taste.ctrl_pressed and taste.keycode >= KEY_0 and taste.keycode <= KEY_8:
		_waehle_eintrag(_werkzeug, TASTEN_WERKZEUGE[taste.keycode - KEY_0])
		_vorschau_leeren()
		return
	if not taste.ctrl_pressed:
		return
	if taste.keycode == KEY_Z and not taste.shift_pressed:
		_rueckgaengig()
	elif taste.keycode == KEY_Y or (taste.keycode == KEY_Z and taste.shift_pressed):
		_wiederholen()


## Regeln prüfen: meldet die Anzahl der Hinweise und den ersten, sonst dass alle Regeln eingehalten sind.
func _pruefen() -> void:
	var befunde := Regeln.pruefe(_zid, _daten)
	if befunde.is_empty():
		_meldung.text = Texte.t("regel.ok")
		return
	_meldung.text = Texte.t("regel.anzahl") % [befunde.size(), Regeln.beschreibe(befunde[0])]


## Speichern ist gesperrt, solange ein harter Befund besteht. Der Grund steht in der Meldung.
func _speichern() -> void:
	var sperre := Regeln.harte(Regeln.pruefe(_zid, _daten))
	if not sperre.is_empty():
		_meldung.text = Texte.t("regel.gesperrt") % Regeln.beschreibe(sperre[0])
		return
	_daten["fine"]["paint"] = GebaeudeDatei.paint_aus_karte(_daten.map)
	DirAccess.make_dir_recursive_absolute(GebaeudeDatei.ordner())
	var ok := GebaeudeDatei.speichere(GebaeudeDatei.ordner().path_join("%s.json" % _zid), _daten)
	_meldung.text = Texte.t("editor.gespeichert") % _zid if ok else Texte.t("editor.speichern_fehlschlag")
