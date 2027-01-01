extends SceneTree
## Blickrichtung eines Möbels: "Möbel drehen" schaltet Süd, Ost, Nord und West durch und speichert sie im Objekt.
## Die Karte bleibt dabei unverändert. Altbestand ohne Grundflächen-Eintrag lässt sich nicht drehen.
## Aufruf: godot --headless --path . --script res://tests/test_moebel_blick.gd
var _fails := 0


func _init() -> void:
	var daten: Dictionary = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	daten.erase("moebel")
	var feld := _freies_feld(daten)
	_pruefe("Es gibt ein freies Feld", feld.x >= 0)
	_pruefe("Einen Stuhl setzen", GebaeudeMoebel.setze(daten, feld, "U") == "")

	_pruefe("Die Richtung ist zuerst nicht gespeichert", not daten.moebel[0].has("blick"))
	_pruefe("Erstes Drehen zeigt nach Süden", GebaeudeMoebel.drehe(daten, feld) == "" and daten.moebel[0].blick == "sued")
	_pruefe("Zweites Drehen zeigt nach Osten", GebaeudeMoebel.drehe(daten, feld) == "" and daten.moebel[0].blick == "ost")
	_pruefe("Drittes Drehen zeigt nach Norden", GebaeudeMoebel.drehe(daten, feld) == "" and daten.moebel[0].blick == "nord")
	_pruefe("Viertes Drehen zeigt nach Westen", GebaeudeMoebel.drehe(daten, feld) == "" and daten.moebel[0].blick == "west")
	_pruefe("Fünftes Drehen beginnt wieder mit Süden", GebaeudeMoebel.drehe(daten, feld) == "" and daten.moebel[0].blick == "sued")
	_pruefe("Die Karte bleibt beim Drehen gleich", daten.map[feld.y][feld.x] == "U")

	daten.map[feld.y] = daten.map[feld.y].substr(0, feld.x) + "N" + daten.map[feld.y].substr(feld.x + 1)
	_pruefe("Altbestand ohne Eintrag lässt sich nicht drehen", GebaeudeMoebel.drehe(daten, feld) == "moebel.kein_objekt")
	_pruefe("Alle vier Richtungen gibt es", GebaeudeMoebel.BLICKE.size() == 4)

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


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


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
