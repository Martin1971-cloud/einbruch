extends SceneTree
## Format der Gebäudedateien: jeder Beute-Eintrag trägt seine Angaben selbst (Art, Wert, Gewicht, Größe),
## Deko ist leer, und jede Datei hat Version und Oberflächen. Namen kommen weiter aus den Texten.
## Aufruf: godot --headless --path . --script res://tests/test_gebaeude_format.gd
var _fails := 0
const PFLICHT := ["id", "kat", "pos", "value", "weight", "size"]
const GROESSEN := ["klein", "mittel", "gross"]


func _init() -> void:
	for pfad in DirAccess.get_files_at("res://gebaeude"):
		if not pfad.ends_with(".json"):
			continue
		var zid := pfad.get_basename()
		var daten := GameData.layout(zid)
		_pruefe("%s: Version 2" % zid, int(daten.get("version", 0)) == 2)
		_pruefe("%s: Oberflächen stehen in der Datei" % zid, daten.get("oberflaeche", {}).has("boden") and daten.get("oberflaeche", {}).has("wand"))
		var katalog: Dictionary = daten.get("moebel_katalog", {})
		for zeile in daten.get("map", []):
			for c in str(zeile):
				if GameData.MOEBEL_GROESSE.has(c):
					_pruefe("%s: Möbel %s hat einen Eintrag im Katalog der Datei" % [zid, c], katalog.has(c))
		for c in katalog:
			for richtung in ["sued", "west", "nord", "ost"]:
				_pruefe("%s: Möbelbild %s %s existiert" % [zid, c, richtung], ResourceLoader.exists(str(katalog[c].bild[richtung])))
		for art in ["H", "stuhl", "sessel", "pflanze", "kasse", "rundtisch", "tisch"]:
			_pruefe("%s: Höhe %s steht in der Datei" % [zid, art], daten.get("hoehen", {}).has(art))
		for art in daten.get("deko_bilder", {}):
			_pruefe("%s: Deko-Bild %s existiert" % [zid, art], ResourceLoader.exists(str(daten.deko_bilder[art])))
		var bilder: Dictionary = daten.get("bilder", {})
		for name in ["TREPPE_LAEUFER", "TREPPE_AUFWAERTS", "TREPPE_ABWAERTS", "WAND_BILD", "THEKE_BILD", "THEKE_FRONT_BILD", "KASSE_AUFSATZ_BILD", "SAFE_KORPUS_BILD", "GEMAELDE_BILD", "SAFE_OFFEN_BILD", "VITRINE_KORPUS_BILD", "VITRINE_DECKEL_BILD", "VITRINE_LANG_KORPUS_BILD", "VITRINE_LANG_DECKEL_BILD", "TUER_MODELL", "FENSTER_MODELL"]:
			_pruefe("%s: Bild %s steht in der Datei" % [zid, name], bilder.has(name))
		for name in bilder:
			for wert in (bilder[name].values() if bilder[name] is Dictionary else [bilder[name]]):
				if wert is String and wert.begins_with("res://"):
					_pruefe("%s: Datei zu %s existiert: %s" % [zid, name, wert], ResourceLoader.exists(wert))
		var modelle: Dictionary = daten.get("modelle", {})
		for code in daten.get("typ_fuer_code", {}):
			var typ: String = daten.typ_fuer_code[code]
			if GameData.MOEBEL_MODELL.has(typ) or typ.ends_with("_glb"):
				_pruefe("%s: 3D-Modell %s für Code %s steht in der Datei" % [zid, typ, code], modelle.has(typ))
		for typ in modelle:
			_pruefe("%s: 3D-Modell %s liegt im Projekt" % [zid, typ], ResourceLoader.exists(str(modelle[typ].pfad)))
		for e in daten.get("loot", []):
			var fehlt := PFLICHT.filter(func(k: String) -> bool: return not e.has(k))
			_pruefe("%s: Beute %s hat alle Angaben (fehlt: %s)" % [zid, e.get("id", "?"), str(fehlt)], fehlt.is_empty())
			_pruefe("%s: Beute %s hat eine Größe aus der Liste" % [zid, e.get("id", "?")], str(e.get("size", "")) in GROESSEN)
			if e.get("kat", "") == "deko":
				_pruefe("%s: Deko %s ist leer" % [zid, e.id], bool(e.get("leer", false)))
	for pfad in DirAccess.get_files_at("res://gebaeude"):
		if not pfad.ends_with(".json"):
			continue
		var zid := pfad.get_basename()
		for schluessel in GameData.layout(zid).get("namen", {}):
			var t: Dictionary = GameData.layout(zid).namen[schluessel]
			_pruefe("%s: Name %s ist in der Datei und im Spiel gleich" % [zid, schluessel], Texte.t(schluessel) == t.de)
	for zid in GameData.TARGETS:
		for e in GameData.TARGETS[zid].loot:
			_pruefe("%s: %s hat Gewicht und Größe für das Spiel" % [zid, e.id], e.has("weight") and e.has("size") and e.has("name"))
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
