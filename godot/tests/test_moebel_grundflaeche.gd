extends SceneTree
## Möbel mit Grundfläche im Editor: ein Möbel belegt alle Felder seiner Grundfläche, Drehung, Entfernen des ganzen
## Möbels, Beute und Altbestand (ein Zeichen je Feld ohne Objekt). Geprüft wird an einer Kopie von kuriositaet.
## Aufruf: godot --headless --path . --script res://tests/test_moebel_grundflaeche.gd
var _fails := 0


func _init() -> void:
	var daten: Dictionary = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	daten.erase("moebel")

	_pruefe("Ein Sessel belegt ein Feld", GebaeudeMoebel.groesse_von("E", false) == Vector2i(1, 1))
	_pruefe("Ein Regal liegt waagerecht 2 × 1", GebaeudeMoebel.groesse_von("R", false) == Vector2i(2, 1))
	_pruefe("Ein Regal senkrecht ist 1 × 2", GebaeudeMoebel.groesse_von("R", true) == Vector2i(1, 2))
	_pruefe("Ein Sessel hat keine Drehung", not GebaeudeMoebel.dreibar("E"))
	_pruefe("Ein Regal hat eine Drehung", GebaeudeMoebel.dreibar("R"))

	var block := _frei_block(daten, Vector2i(3, 1))
	_pruefe("Es gibt einen freien 3 × 1-Block", block.x >= 0)
	_pruefe("Schreibtisch auf den freien Block setzen", GebaeudeMoebel.setze(daten, block, "P") == "")
	_pruefe("Alle 3 Felder tragen das Zeichen P", _alle(daten, block, Vector2i(3, 1), "P"))
	_pruefe("Ein Objekt steht in der Liste", daten.moebel.size() == 1)
	_pruefe("Jedes Feld gehört zum Objekt", GebaeudeMoebel.objekt_bei(daten, block + Vector2i(2, 0)).code == "P")
	_pruefe("Der Anker ist das Feld, auf dem gesetzt wurde", GebaeudeMoebel.anker(daten.moebel[0]) == block)

	_pruefe("Ein Möbel, das ein belegtes Feld streift, wird abgelehnt",
		GebaeudeMoebel.setze(daten, block + Vector2i(1, 0), "R") == "moebel.nicht_frei")
	_pruefe("Ein Möbel am Kartenrand wird abgelehnt", GebaeudeMoebel.setze(daten, Vector2i(0, 0), "P") == "moebel.nicht_frei")
	_pruefe("Ein unbekanntes Zeichen wird abgelehnt", GebaeudeMoebel.setze(daten, block + Vector2i(5, 5), "Q") == "moebel.unbekannt")

	var rand := _frei_block(daten, Vector2i(1, 2), block + Vector2i(4, 0))
	_pruefe("Es gibt einen freien Platz für ein Regal senkrecht", rand.x >= 0)
	var rechts_davor := _zeichen(daten, rand + Vector2i(1, 0))
	_pruefe("Regal senkrecht setzen", GebaeudeMoebel.setze(daten, rand, "R", true) == "")
	_pruefe("Senkrecht belegt das Feld darunter", _zeichen(daten, rand + Vector2i(0, 1)) == "R")
	_pruefe("Senkrecht lässt das Feld rechts unverändert", _zeichen(daten, rand + Vector2i(1, 0)) == rechts_davor)
	_pruefe("Das Objekt merkt sich die Drehung als 1 × 2", int(daten.moebel[1].breite) == 1 and int(daten.moebel[1].tiefe) == 2)

	_pruefe("Entfernen über ein beliebiges Feld des Schreibtischs", GebaeudeMoebel.entferne(daten, block + Vector2i(2, 0)) == "")
	_pruefe("Nach dem Entfernen sind alle 3 Felder wieder frei", _alle(daten, block, Vector2i(3, 1), "."))
	_pruefe("Das Objekt ist aus der Liste verschwunden", daten.moebel.size() == 1)
	_pruefe("Das Regal bleibt unberührt", GebaeudeMoebel.objekt_bei(daten, rand).code == "R")

	var beute := _frei_block(daten, Vector2i(3, 1), rand + Vector2i(4, 0))
	daten.loot.append({"id": "test", "pos": [beute.x + 1, beute.y]})
	_pruefe("Beute auf einem Feld der Fläche verhindert das Setzen", GebaeudeMoebel.setze(daten, beute, "P") == "moebel.beute_dort")
	_pruefe("Abgelehntes Setzen ändert nichts", _alle(daten, beute, Vector2i(3, 1), "."))
	daten.loot.pop_back()
	_pruefe("Ohne Beute geht das Setzen wieder", GebaeudeMoebel.setze(daten, beute, "P") == "")
	daten.loot.append({"id": "test", "pos": [beute.x, beute.y]})
	_pruefe("Beute auf dem Möbel verhindert das Entfernen", GebaeudeMoebel.entferne(daten, beute) == "moebel.beute_dort")
	_pruefe("Ein abgelehntes Entfernen lässt das Möbel stehen", _alle(daten, beute, Vector2i(3, 1), "P"))

	var alt := _frei_block(daten, Vector2i(1, 1), beute + Vector2i(4, 0))
	daten.map[alt.y] = daten.map[alt.y].substr(0, alt.x) + "N" + daten.map[alt.y].substr(alt.x + 1)
	_pruefe("Altbestand: ein Zeichen ohne Objekt gehört zu keinem Objekt", GebaeudeMoebel.objekt_bei(daten, alt).is_empty())
	_pruefe("Altbestand: ein Zeichen ohne Objekt lässt sich entfernen", GebaeudeMoebel.entferne(daten, alt) == "")
	_pruefe("Altbestand: danach ist das Feld frei", _zeichen(daten, alt) == ".")

	_pruefe_sichtbare_groesse()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Ein freier Block der Größe groesse: alle Felder "." ohne Beute. Liefert (-1, -1) wenn keiner gefunden wird.
## Mit "nach" wird erst ab dieser Zeile gesucht, damit Blöcke nicht überlappen.
func _frei_block(daten: Dictionary, groesse: Vector2i, nach := Vector2i.ZERO) -> Vector2i:
	for y in range(daten.map.size()):
		for x in range(daten.map[y].length()):
			var feld := Vector2i(x, y)
			if feld.y < nach.y or (feld.y == nach.y and feld.x < nach.x):
				continue
			if _passt(daten, feld, groesse):
				return feld
	return Vector2i(-1, -1)


func _passt(daten: Dictionary, feld: Vector2i, groesse: Vector2i) -> bool:
	for dy in groesse.y:
		for dx in groesse.x:
			var f := feld + Vector2i(dx, dy)
			if _zeichen(daten, f) != "." or _beute_dort(daten, f):
				return false
	return true


func _beute_dort(daten: Dictionary, feld: Vector2i) -> bool:
	for l in daten.loot:
		if Vector2i(int(l.pos[0]), int(l.pos[1])) == feld:
			return true
	return false


func _alle(daten: Dictionary, anker: Vector2i, groesse: Vector2i, zeichen: String) -> bool:
	for dy in groesse.y:
		for dx in groesse.x:
			if _zeichen(daten, anker + Vector2i(dx, dy)) != zeichen:
				return false
	return true


func _zeichen(daten: Dictionary, feld: Vector2i) -> String:
	return daten.map[feld.y][feld.x]


## Die Grundfläche zeigt, was man sieht: längere Möbel füllen ihre Länge im Spiel zu mindestens vier Fünfteln.
func _pruefe_sichtbare_groesse() -> void:
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	for code in GameData.MOEBEL_GROESSE:
		var feld: Vector2i = GameData.MOEBEL_GROESSE[code]
		var lang := maxi(feld.x, feld.y)
		if lang == 1:
			continue
		var typ: String = GameData.MOEBEL_TYP_FUER_CODE[code]
		var platz := AABB(Vector3.ZERO, Vector3(feld.x, 0, feld.y))
		var modell: Node3D = welt._stelle_modell(typ, platz, "sued")
		var sichtbar: float = (modell.transform * welt._modell_box(modell)).size.x
		_pruefe("%s füllt %d Felder (%.2f m)" % [typ, lang, sichtbar], sichtbar >= 0.8 * lang)
	welt.free()


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
