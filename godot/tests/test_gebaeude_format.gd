extends SceneTree
## Format der Gebäudedateien: Eine Gebäudedatei enthält nur Angaben, die nur dieses Gebäude betreffen.
## Gemeinsame Daten (Möbel, Bilder, Höhen, Regeln, Gegenstände) liegen einmal in daten/ und werden nur über
## ihre IDs angesprochen. Jeder Verweis muss auf einen vorhandenen Eintrag zeigen.
## Aufruf: godot --headless --path . --script res://tests/test_gebaeude_format.gd
var _fails := 0
const PFLICHT := ["id", "kat", "pos", "value", "weight", "size"]
const GROESSEN := ["klein", "mittel", "gross"]
## Schlüssel, die nicht in die Gebäudedatei gehören: gemeinsame Daten stehen in daten/, Texte in scripts/texte.gd.
const NICHT_IN_DATEI := ["moebel_katalog", "bilder", "hoehen", "deko_bilder", "modelle", "namen"]
const RICHTUNGEN := ["sued", "west", "nord", "ost"]
const BILDER := ["TREPPE_LAEUFER", "TREPPE_AUFWAERTS", "TREPPE_ABWAERTS", "WAND_BILD", "THEKE_BILD", "THEKE_FRONT_BILD", "KASSE_AUFSATZ_BILD", "SAFE_KORPUS_BILD", "GEMAELDE_BILD", "SAFE_OFFEN_BILD", "VITRINE_KORPUS_BILD", "VITRINE_DECKEL_BILD", "VITRINE_LANG_KORPUS_BILD", "VITRINE_LANG_DECKEL_BILD", "TUER_MODELL", "FENSTER_MODELL"]


func _init() -> void:
	_pruefe_gemeinsame_daten()
	for pfad in DirAccess.get_files_at("res://gebaeude"):
		if pfad.ends_with(".json"):
			_pruefe_gebaeude(pfad.get_basename())
	for zid in GameData.TARGETS:
		for e in GameData.TARGETS[zid].loot:
			_pruefe("%s: %s hat Gewicht und Größe für das Spiel" % [zid, e.id], e.has("weight") and e.has("size") and e.has("name"))
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Die gemeinsamen Dateien: alle Bilder, Modelle und Höhen müssen vorhanden sein.
func _pruefe_gemeinsame_daten() -> void:
	for typ in GameData.MOEBEL_BILD:
		for richtung in RICHTUNGEN:
			_pruefe("daten: Möbelbild %s %s existiert" % [typ, richtung], ResourceLoader.exists(str(GameData.MOEBEL_BILD[typ][richtung])))
	for code in GameData.MOEBEL_GROESSE:
		_pruefe("daten: Möbel %s hat einen Typ" % code, GameData.MOEBEL_TYP_FUER_CODE.has(code))
		_pruefe("daten: Möbel %s hat ein Bild für seinen Typ" % code, GameData.MOEBEL_BILD.has(GameData.MOEBEL_TYP_FUER_CODE.get(code, "")))
	for typ in GameData.MOEBEL_MODELL:
		_pruefe("daten: 3D-Modell %s liegt im Projekt" % typ, ResourceLoader.exists(str(GameData.MOEBEL_MODELL[typ].pfad)))
	for art in GameData.DEKO_BILD:
		_pruefe("daten: Deko-Bild %s existiert" % art, ResourceLoader.exists(str(GameData.DEKO_BILD[art])))
	for name in BILDER:
		var wert = GameData.BILDER_DATEN.bilder[name]
		for pfad in (wert.values() if wert is Dictionary else [wert]):
			if pfad is String and pfad.begins_with("res://"):
				_pruefe("daten: Datei zu %s existiert: %s" % [name, pfad], ResourceLoader.exists(pfad))
	for art in GameData.OBJEKT_HOEHE:
		_pruefe("daten: Höhe %s ist eine Zahl" % art, GameData.OBJEKT_HOEHE[art] is float or GameData.OBJEKT_HOEHE[art] is int)
	for code in GameData.MOEBEL_NEU_CODES:
		_pruefe("daten: Neues Möbel %s ist bekannt" % code, GameData.MOEBEL_GROESSE.has(code))


func _pruefe_gebaeude(zid: String) -> void:
	var daten := GameData.layout(zid)
	_pruefe("%s: Version 2" % zid, int(daten.get("version", 0)) == 2)
	for schluessel in NICHT_IN_DATEI:
		_pruefe("%s: %s steht nicht in der Gebäudedatei" % [zid, schluessel], not daten.has(schluessel))
	var ob: Dictionary = daten.get("oberflaeche", {})
	_pruefe("%s: Oberflächen stehen in der Datei" % zid, ob.has("boden") and ob.has("wand"))
	var arten := {"boden": "boden", "vorplatz": "boden", "aussen": "aussen", "wand": "wand", "wand_vorn": "wand"}
	for rolle in ob:
		var id := str(ob[rolle])
		_pruefe("%s: Fläche %s verweist auf eine Kachel der passenden Art (%s)" % [zid, rolle, id],
			GameData.OBERFLAECHEN.has(id) and GameData.OBERFLAECHEN[id].art == arten.get(rolle, "?"))
	var typen: Dictionary = daten.get("typ_fuer_code", {})
	for zeile in daten.get("map", []):
		for c in str(zeile):
			if GameData.MOEBEL_GROESSE.has(c):
				_pruefe("%s: Möbel %s ist im gemeinsamen Katalog bekannt" % [zid, c], GameData.MOEBEL_GROESSE.has(c))
	for code in typen:
		var typ := str(typen[code])
		if typ.ends_with("_glb"):
			_pruefe("%s: 3D-Modell %s für Code %s ist bekannt" % [zid, typ, code], GameData.MOEBEL_MODELL.has(typ))
	for e in daten.get("loot", []):
		var fehlt := PFLICHT.filter(func(k: String) -> bool: return not e.has(k))
		_pruefe("%s: Beute %s hat alle Angaben (fehlt: %s)" % [zid, e.get("id", "?"), str(fehlt)], fehlt.is_empty())
		_pruefe("%s: Beute %s ist in den Gegenständen bekannt" % [zid, e.get("id", "?")], GameData.ITEMS.has(e.get("id", "")))
		_pruefe("%s: Beute %s hat eine Größe aus der Liste" % [zid, e.get("id", "?")], str(e.get("size", "")) in GROESSEN)
		if e.get("kat", "") == "deko":
			_pruefe("%s: Deko %s ist leer" % [zid, e.id], bool(e.get("leer", false)))


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
