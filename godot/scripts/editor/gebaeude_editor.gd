extends Control
## Gebäude-Editor: Eigenständige Szene, die dieselben Gebäudedateien wie das Spiel bearbeitet.
## Starten: godot --path godot res://scenes/editor/gebaeude_editor.tscn
## Werkzeuge: Wand (Feld zur Wand machen), Boden (Wand entfernen), Tür, Fenster. Rechtsklick wirkt wie Boden.

var _auswahl: OptionButton
var _ansicht: GrundrissAnsicht
var _meldung: Label
var _werkzeug: OptionButton
var _zid := ""
var _daten := {}
var _etage := 0
var _rand: Array[SpinBox] = []
var _verlauf := EditorVerlauf.new()
var _treppe_start := Vector2i(-1, -1)
var _moebel_code: OptionButton


func _ready() -> void:
	var kopf := HBoxContainer.new()
	add_child(kopf)
	_auswahl = OptionButton.new()
	for zid in _gebaeude_ids():
		_auswahl.add_item(zid)
	_auswahl.item_selected.connect(func(i: int): _lade(_auswahl.get_item_text(i)))
	kopf.add_child(_auswahl)
	for etage in [["EG", 0], ["OG", 1]]:
		var knopf := Button.new()
		knopf.text = etage[0]
		knopf.pressed.connect(func(): _zeige_etage(etage[1]))
		kopf.add_child(knopf)
	_werkzeug = OptionButton.new()
	for w in [["editor.wand", "wand"], ["editor.boden", "boden"], ["editor.tuer", "tuer"], ["editor.fenster", "fenster"], ["editor.fenster_sicher", "fenster_sicher"], ["editor.treppe", "treppe"], ["editor.moebel", "moebel"], ["editor.fluchtwagen", "fluchtwagen"]]:
		_werkzeug.add_item(Texte.t(w[0]))
		_werkzeug.set_item_metadata(_werkzeug.item_count - 1, w[1])
	kopf.add_child(_werkzeug)
	_moebel_code = OptionButton.new()
	for code in GebaeudeMoebel.CODES:
		_moebel_code.add_item("%s %s" % [code, Texte.t("moebel.%s" % code.to_lower())])
		_moebel_code.set_item_metadata(_moebel_code.item_count - 1, code)
	kopf.add_child(_moebel_code)
	var speichern := Button.new()
	speichern.text = Texte.t("editor.speichern")
	speichern.pressed.connect(_speichern)
	kopf.add_child(speichern)
	var pruefen := Button.new()
	pruefen.text = Texte.t("editor.pruefen")
	pruefen.pressed.connect(_pruefen)
	kopf.add_child(pruefen)
	for verlauf in [["editor.rueckgaengig", _rueckgaengig], ["editor.wiederholen", _wiederholen]]:
		var knopf := Button.new()
		knopf.text = Texte.t(verlauf[0])
		knopf.pressed.connect(verlauf[1])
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
	_ansicht = GrundrissAnsicht.new()
	_ansicht.position = Vector2(0, 76)
	_ansicht.feld_geklickt.connect(_klick)
	add_child(_ansicht)
	if _auswahl.item_count > 0:
		_lade(_auswahl.get_item_text(0))


## Alle Gebäudedateien. Fehlt der Ordner neben der EXE, gelten die mitgelieferten Dateien.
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
	_auswahl.select(_gebaeude_ids().find(zid))
	_verlauf.leeren()
	_treppe_start = Vector2i(-1, -1)
	_daten = GebaeudeDatei.lade(_pfad(zid))
	_zeige_etage(_etage)
	_meldung.text = Texte.t("editor.geladen") % zid


func _zeige_etage(nr: int) -> void:
	_etage = nr
	var etagen: Array = _daten.get("floors", [])
	if etagen.size() <= nr:
		return
	_ansicht.zeilen = _daten.get("map", [])
	_ansicht.von = int(etagen[nr].rows[0])
	_ansicht.bis = int(etagen[nr].rows[1])
	_ansicht.custom_minimum_size = Vector2(_ansicht.zeilen[0].length() * GrundrissAnsicht.FELD, (_ansicht.bis - _ansicht.von) * GrundrissAnsicht.FELD) if _ansicht.zeilen.size() > 0 else Vector2.ZERO
	_ansicht.queue_redraw()


func _klick(feld: Vector2i, links: bool) -> void:
	var werk: String = _werkzeug.get_item_metadata(_werkzeug.selected) if _werkzeug.selected >= 0 else "wand"
	if werk == "treppe":
		_treppe_klick(feld, links)
		return
	if werk == "moebel":
		_moebel_klick(feld, links)
		return
	if werk == "fenster_sicher" and links:
		_fenster_sicher_klick(feld)
		return
	if werk == "fluchtwagen" and links:
		_fluchtwagen_klick(feld)
		return
	if not links:
		werk = "boden"
	var zeilen: Array = _daten.map
	var zeile: String = zeilen[feld.y]
	var alt := zeile[feld.x]
	var neu := _neues_zeichen(alt, werk)
	if neu == alt:
		return
	_verlauf.merken(EditorVerlauf.kopie(_daten))
	zeilen[feld.y] = zeile.substr(0, feld.x) + neu + zeile.substr(feld.x + 1)
	_tuer_liste_anpassen(feld, alt, neu)
	_zeige_etage(_etage)


## Fluchtwagen: Linksklick setzt ihn auf ein Außenfeld, sonst bleibt er an seinem Platz.
func _fluchtwagen_klick(feld: Vector2i) -> void:
	var vorher := EditorVerlauf.kopie(_daten)
	var fehler := GebaeudeFluchtwagen.setze(_daten, feld)
	if fehler != "":
		_meldung.text = Texte.t(fehler)
		return
	_verlauf.merken(vorher)
	_meldung.text = Texte.t("editor.fluchtwagen_gesetzt")


## Einbruchssicheres Glas: auf einer Wand wird ein sicheres Fenster gesetzt, auf einem Fenster wird der Schalter umgeschaltet.
func _fenster_sicher_klick(feld: Vector2i) -> void:
	var zeile: String = _daten.map[feld.y]
	var alt := zeile[feld.x]
	var vorher := EditorVerlauf.kopie(_daten)
	if alt == "W":
		_daten.map[feld.y] = zeile.substr(0, feld.x) + "F" + zeile.substr(feld.x + 1)
		_tuer_liste_anpassen(feld, alt, "F")
		GebaeudeFenster.setze_sicher(_daten, feld, true)
	elif alt == "F":
		GebaeudeFenster.setze_sicher(_daten, feld, not GebaeudeFenster.ist_sicher(_daten, feld))
	else:
		_meldung.text = Texte.t("fenster.keine_wand")
		return
	_verlauf.merken(vorher)
	_zeige_etage(_etage)
	_meldung.text = Texte.t("fenster.sicher_ja" if GebaeudeFenster.ist_sicher(_daten, feld) else "fenster.sicher_nein")


## Möbel: Linksklick setzt das gewählte Möbel auf ein freies Feld, Rechtsklick entfernt es.
func _moebel_klick(feld: Vector2i, links: bool) -> void:
	var vorher := EditorVerlauf.kopie(_daten)
	var fehler: String
	if links:
		var code: String = _moebel_code.get_item_metadata(_moebel_code.selected)
		fehler = GebaeudeMoebel.setze(_daten, feld, code)
	else:
		fehler = GebaeudeMoebel.entferne(_daten, feld)
	if fehler != "":
		_meldung.text = Texte.t(fehler)
		return
	_verlauf.merken(vorher)
	_zeige_etage(_etage)
	_meldung.text = Texte.t("editor.moebel_gesetzt" if links else "editor.moebel_entfernt")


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
func _tuer_liste_anpassen(feld: Vector2i, alt: String, neu: String) -> void:
	var liste: Array = _daten.get("doors", [])
	if neu == "D":
		liste.append({"cplx": 35, "id": "tuer_%d_%d" % [feld.x, feld.y], "locked": true, "pos": [feld.x, feld.y], "res": 30, "stil": "haus"})
	elif neu == "F":
		liste.append({"cplx": 15, "id": "fenster_%d_%d" % [feld.x, feld.y], "kind": "glas", "locked": true, "pos": [feld.x, feld.y], "res": 15, "sicher": false})
	elif alt == "D" or alt == "F":
		for i in range(liste.size() - 1, -1, -1):
			if liste[i].pos == [feld.x, feld.y]:
				liste.remove_at(i)
	_daten["doors"] = liste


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


## Strg+Z nimmt zurück, Strg+Y oder Strg+Umschalt+Z wiederholt.
func _unhandled_key_input(event: InputEvent) -> void:
	var taste := event as InputEventKey
	if taste == null or not taste.pressed or not taste.ctrl_pressed:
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
