extends SceneTree
## Raumabnahme: Eine abgenommene Etage wird erst wieder im Bild geprüft, wenn sich etwas an ihrem Aussehen ändert.
## Der Fingerabdruck umfasst Grundriss, Deko, Beute, Möbel, Lampen, Modelle und den Darstellungscode.
## Aufruf: godot --headless --path . --script res://tools/raumabnahme.gd -- status
##         godot --headless --path . --script res://tools/raumabnahme.gd -- abnehmen <Gebäude> [Etage]
## Abnehmen erst, wenn der Auftraggeber den Raum für fertig erklärt hat.
const DATEI := "res://tools/abnahmen.json"
const DARSTELLUNG := ["res://scripts/screens/execution_welt.gd", "res://scripts/screens/execution_grund.gd"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var stand := lade()
	if args.size() >= 2 and args[0] == "abnehmen":
		var d := GebaeudeDatei.lade("res://gebaeude/%s.json" % args[1])
		if d.is_empty():
			print("Unbekanntes Gebäude: %s" % args[1])
			quit(1)
			return
		var heute := Time.get_date_string_from_system()
		for e in etagen(d):
			if args.size() < 3 or e.id == args[2]:
				stand["%s/%s" % [args[1], e.id]] = {"abdruck": abdruck(d, e.rows), "datum": heute}
				print("abgenommen: %s %s" % [args[1], e.id])
		FileAccess.open(DATEI, FileAccess.WRITE).store_string(JSON.stringify(stand, "  ") + "\n")
	else:
		for datei in DirAccess.get_files_at("res://gebaeude"):
			if datei.ends_with(".json"):
				var d := GebaeudeDatei.lade("res://gebaeude/" + datei)
				for e in etagen(d):
					var name := "%s/%s" % [datei.get_basename(), e.id]
					print("%s\t%s" % [name, status(stand, name, abdruck(d, e.rows))])
	quit(0)


static func lade() -> Dictionary:
	var gelesen = JSON.parse_string(FileAccess.get_file_as_string(DATEI)) if FileAccess.file_exists(DATEI) else null
	return gelesen if gelesen is Dictionary else {}


static func status(stand: Dictionary, name: String, jetzt: String) -> String:
	if not stand.has(name):
		return "prüfen (nie abgenommen)"
	if stand[name].abdruck != jetzt:
		return "prüfen (geändert seit %s)" % stand[name].datum
	return "abgenommen am %s" % stand[name].datum


## Etagen mit ihren Zeilen der Karte; ein Gebäude ohne Etagen ist ein Erdgeschoss.
static func etagen(d: Dictionary) -> Array:
	return d.get("floors", [{"id": "eg", "rows": [0, d.map.size()]}])


static func abdruck(d: Dictionary, rows: Array) -> String:
	var von := int(rows[0])
	var bis := int(rows[1])
	var drin := func(y: float) -> bool: return y >= von and y < bis
	var teile := {
		"karte": d.map.slice(von, bis),
		"deko": d.get("deko", []).filter(func(e): return drin.call(float(e.rect[1]) / Sim.SUB)),
		"zeichnung": d.fine.paint.filter(func(r): return drin.call(float(r[1]) / Sim.SUB)),
		"beute": d.get("loot", []).filter(func(l): return drin.call(float(l.pos[1]))),
		"moebel": d.get("moebel", []).filter(func(m): return drin.call(float(GebaeudeMoebel.anker(m).y))),
		"lampen": d.get("lichter", []).filter(func(l): return drin.call(float(l.feld[1]))),
		"wahl": d.get("modellwahl", {}),
		"oberflaeche": d.get("oberflaeche", {}),
	}
	teile["modelle"] = _modelle(d, teile.karte, teile.deko)
	teile["code"] = DARSTELLUNG.map(func(p): return FileAccess.get_md5(p))
	return JSON.stringify(teile, "", true).md5_text()


## Eintrag und Datei jedes Modells, das auf der Etage zu sehen ist.
static func _modelle(d: Dictionary, karte: Array, deko: Array) -> Dictionary:
	var arten := {}
	for e in deko:
		arten[str(e.kind)] = true
	for zeile in karte:
		for zeichen in String(zeile):
			var typ: String = GameData.MOEBEL_TYP_FUER_CODE.get(zeichen, "")
			for art in d.get("modellwahl", {}).get(typ, [typ]):
				arten[art] = true
	var aus := {}
	for art in arten:
		if GameData.MOEBEL_MODELL.has(art):
			var eintrag: Dictionary = GameData.MOEBEL_MODELL[art]
			aus[art] = [eintrag, FileAccess.get_md5(eintrag.pfad)]
	return aus
