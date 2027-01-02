extends SceneTree
## Speichern im Editor: die Zeichnung folgt der Karte, Möbel und Formatversion bleiben beim Schreiben und Lesen erhalten.
## Geschrieben wird eine Kopie unter user://, die echten Gebäudedateien bleiben unberührt.
## Aufruf: godot --headless --path . --script res://tests/test_editor_speichern.gd
var _fails := 0


func _init() -> void:
	var daten: Dictionary = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	daten.erase("moebel")
	var feld := _freies_feld(daten)
	_pruefe("Es gibt ein freies Feld für ein Möbel", feld.x >= 0)
	_pruefe("Pflanze setzen", GebaeudeMoebel.setze(daten, feld, "N") == "")

	GebaeudeDatei.aktualisiere_zeichnung(daten)
	_pruefe("Die Zeichnung enthält das neue Möbel", _zeichnung_hat(daten, feld, "N"))

	var pfad := "user://test_speichern.json"
	_pruefe("Speichern schreibt die Datei", GebaeudeDatei.speichere(pfad, daten))
	var gelesen := GebaeudeDatei.lade(pfad)
	_pruefe("Die Karte bleibt beim Speichern gleich", gelesen.map == daten.map)
	_pruefe("Die Liste der Möbel bleibt erhalten", gelesen.moebel.size() == 1 and GebaeudeMoebel.anker(gelesen.moebel[0]) == feld)
	_pruefe("Die Zeichnung bleibt erhalten", gelesen.fine.paint == JSON.parse_string(JSON.stringify(daten.fine.paint)))
	_pruefe("Die Formatversion steht in der Datei", int(gelesen.get("version", 0)) == GebaeudeDatei.FORMAT_VERSION)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pfad))

	var vorher := _stufen(daten)
	_pruefe("Das Gebäude gibt eine Stufenzahl vor", not vorher.is_empty())
	GebaeudeDatei.aktualisiere_zeichnung(daten)
	_pruefe("Die Stufenzahl bleibt beim Speichern erhalten", _stufen(daten) == vorher)
	_pruefe("Das Gebäude hat eine eigene Polizeizeit wie der Kiosk", GameData.POLIZEI.get("kuriositaet") == GameData.POLIZEI["kiosk"])

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _stufen(daten: Dictionary) -> Array:
	return daten.fine.paint.filter(func(r): return r.size() > 5).map(func(r): return [float(r[0]), float(r[1]), float(r[5])])


func _freies_feld(daten: Dictionary) -> Vector2i:
	for y in range(daten.map.size()):
		for x in range(daten.map[y].length()):
			if daten.map[y][x] == "." and not _beute_dort(daten, Vector2i(x, y)) and GebaeudeDeko.eintrag_bei(daten, Vector2i(x, y)).is_empty():
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _beute_dort(daten: Dictionary, feld: Vector2i) -> bool:
	for l in daten.loot:
		if Vector2i(int(l.pos[0]), int(l.pos[1])) == feld:
			return true
	return false


func _zeichnung_hat(daten: Dictionary, feld: Vector2i, code: String) -> bool:
	for r in daten.fine.paint:
		if r[4] == code and feld.x * 16 >= int(r[0]) and feld.x * 16 < int(r[2]) and feld.y * 16 >= int(r[1]) and feld.y * 16 < int(r[3]):
			return true
	return false


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
