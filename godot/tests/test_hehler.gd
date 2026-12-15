extends SceneTree
## Prüft den Hehler: jede Beute hat eine bekannte Kategorie, und die Auszahlung folgt dem gewählten Satz.
var _fails := 0

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

func _initialize() -> void:
	for t in GameData.TARGETS.values():
		for l in t.get("loot", []):
			_check(GameData.KATEGORIEN.has(str(l.get("kat", ""))), "Beute %s hat eine Kategorie" % l.id)
	var beute := [[1000, "kunst"], [1000, "bargeld"]]
	_check(GameData.auszahlung(beute, "bar") == 1300, "Bargeld-Hehler: 40 % Kunst + 90 % Bargeld (1300)")
	_check(GameData.auszahlung(beute, "kunst") == 1200, "Kunsthändler: 80 % Kunst + 40 % Bargeld (1200)")
	_check(GameData.auszahlung([[1000, "kunst"]], "kunst") == 800, "Kunsthändler zahlt 80 % für Kunst")
	_check(GameData.auszahlung([[1000, "schmuck"]], "gold") == 800, "Goldschmied zahlt 80 % für Schmuck")
	_check(GameData.auszahlung([[1000, "metall"]], "gold") == 750, "Goldschmied zahlt 75 % für Metall")
	_check(GameData.auszahlung([[1000, "kunst"]], "gold") == 400, "Goldschmied zahlt 40 % für Kunst")
	_check(GameData.auszahlung([[1000, "kunst"]], "unbekannt") == 400, "Unbekannter Hehler fällt auf den ersten zurück")
	_check(GameData.auszahlung([], "bar") == 0, "Ohne Beute keine Auszahlung")
	_check(GameData.schaetzung([[1000, "bargeld"]]) == 567, "Schätzung ist der Mittelwert über alle Hehler (900, 400, 400 → 567)")
	var orte := []
	for id in GameData.HEHLER_ORDER:
		_check(Texte.t("hehler." + id) != "hehler." + id, "Name vorhanden: %s" % id)
		_check(Texte.t("hehler.%s.info" % id) != "hehler.%s.info" % id, "Beschreibung vorhanden: %s" % id)
		var lage: Array = GameData.HEHLER[id].karte
		_check(lage[0] > 0 and lage[0] < 1 and lage[1] > 0 and lage[1] < 1, "Lage auf der Karte liegt innen: %s" % id)
		for ort in orte:
			_check(Vector2(ort[0], ort[1]).distance_to(Vector2(lage[0], lage[1])) > 0.05, "Hehler %s liegt nicht über einem anderen Punkt" % id)
		orte.append(lage)
	_check(GameData.HEHLER_BESUCH_H > 0.0, "Ein Besuch beim Hehler kostet Zeit")
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
