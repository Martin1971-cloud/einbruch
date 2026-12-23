extends SceneTree
## Grundfläche ändern: Karte und Zeichnung bleiben zueinander passend, Hinzufügen und Entfernen heben sich auf,
## und ein Rand mit Inhalt wird abgelehnt, ohne die Datei zu verändern.
## Aufruf: godot --headless --path . --script res://tests/test_gebaeude_groesse.gd
var _fails := 0


func _init() -> void:
	for name in DirAccess.get_files_at("res://gebaeude"):
		if not name.ends_with(".json"):
			continue
		var orig := GebaeudeDatei.lade("res://gebaeude/" + name)
		if not orig.has("map"):
			continue
		var daten := _kopie(orig)
		var fehler := GebaeudeGroesse.aendere(daten, 2, 1, 1, 2)
		_pruefe("%s: Rand ringsum hinzufügen" % name, fehler == "")
		_pruefe("%s: Karte und Zeichnung passen nach dem Hinzufügen" % name, _passt(daten))
		_pruefe("%s: Die Etagen decken die ganze Karte nach dem Hinzufügen" % name, _etagen_decken(daten))
		fehler = GebaeudeGroesse.aendere(daten, -2, -1, -1, -2)
		_pruefe("%s: Rand wieder entfernen" % name, fehler == "")
		_pruefe("%s: Hinzufügen und Entfernen heben sich auf" % name, _ohne_etagen(daten) == _ohne_etagen(orig))

	var kiosk := GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	var vorher := JSON.stringify(kiosk)
	var grund := GebaeudeGroesse.aendere(kiosk, -5, 0, 0, 0)
	_pruefe("Links entfernen mit Möbeln am Rand wird abgelehnt", grund != "")
	_pruefe("Abgelehnt: Datei bleibt unverändert", JSON.stringify(kiosk) == vorher)

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _kopie(daten: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(daten))


## Jedes Feld der Karte hat dasselbe Zeichen wie die Zeichnung an dieser Stelle.
## Die erste Etage beginnt oben in der Karte, die letzte endet unten; neue Zeilen sind damit im Grundriss sichtbar.
func _etagen_decken(daten: Dictionary) -> bool:
	var etagen: Array = daten.get("floors", [])
	if etagen.is_empty():
		return true
	return int(etagen[0].rows[0]) == 0 and int(etagen[-1].rows[1]) == daten.map.size()


## Karte und Rest ohne Etagen: die Etagen dürfen sich am Rand um die neuen Zeilen verschieben.
func _ohne_etagen(daten: Dictionary) -> String:
	var kopie := daten.duplicate()
	kopie.erase("floors")
	return JSON.stringify(kopie)


func _passt(daten: Dictionary) -> bool:
	var bild := {}
	for r in daten.fine.paint:
		for y in range(int(r[1]) / 16, ceili(float(r[3]) / 16.0)):
			for x in range(int(r[0]) / 16, ceili(float(r[2]) / 16.0)):
				bild[Vector2i(x, y)] = str(r[4])
	for y in range(daten.map.size()):
		var zeile: String = daten.map[y]
		for x in range(zeile.length()):
			if zeile[x] != bild.get(Vector2i(x, y), "o"):
				return false
	return true


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
