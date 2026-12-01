extends SceneTree
## Beutestand in Planung und Ausführung: Stückzahl, Wert je Ermittlungsstufe, wer trägt was,
## und "noch übrig" nur bei genauer Kenntnis. Dekoobjekte zählen nicht.
## Aufruf: godot --headless --path . --script res://tests/test_beute_stand.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	if not cond:
		print("  FAIL " + label)
		_fails += 1


func _ziel() -> Dictionary:
	return {"loot": [
		{"id": "a", "value": 1000},
		{"id": "b", "value": 2000},
		{"id": "c", "value": 3000},
		{"id": "deko", "value": 0, "leer": true},
	]}


func _init() -> void:
	var ziel := _ziel()
	var namen := {"teo": "Teodor", "ilja": "Ilja"}
	# Genaue Kenntnis: Stufe 2, zwei von drei Stück
	var t2 := GameData.beute_text(ziel, {"a": "teo", "b": "ilja"}, 2, namen)
	_check(t2 == "Beute 2 von 3 · 3.000 € von 6.000 € · noch 1 übrig  |  Teodor 1 (1.000 €), Ilja 1 (2.000 €)", "Stufe 2 mit Rest: %s" % t2)
	# Alles eingesammelt, auch über mehrere Personen
	var alle := GameData.beute_text(ziel, {"a": "teo", "b": "ilja", "c": "teo"}, 2, namen)
	_check(alle == "Beute 3 von 3 · 6.000 € von 6.000 € · alles eingesammelt  |  Teodor 2 (4.000 €), Ilja 1 (2.000 €)", "Stufe 2 komplett: %s" % alle)
	# Stufe 0: Wert als Spanne, kein "noch übrig"
	var t0 := GameData.beute_text(ziel, {"a": "teo", "b": "ilja"}, 0, namen)
	_check(t0 == "Beute 2 von 3 · 2.000 – 4.000 € von 4.000 – 8.000 €  |  Teodor 1 (1.000 – 1.000 €), Ilja 1 (1.000 – 3.000 €)", "Stufe 0 Spanne: %s" % t0)
	# Nichts genommen: keine Personenzeile
	var leer := GameData.beute_text(ziel, {}, 2, namen)
	_check(leer == "Beute 0 von 3 · 0 € von 6.000 € · noch 3 übrig", "nichts genommen: %s" % leer)
	# Stufe 1 ohne Rest-Zeile
	var t1 := GameData.beute_text(ziel, {"c": "ilja"}, 1, namen)
	_check(not t1.contains("übrig") and t1.contains("Ilja 1"), "Stufe 1 ohne Rest: %s" % t1)
	# Beutesack nach Füllstufe, mindestens 1 und höchstens 3
	_check(GameData.beutesack_pfad(0).ends_with("loot_rucksack_1.png"), "Sack bei 0 auf Stufe 1")
	_check(GameData.beutesack_pfad(5).ends_with("loot_rucksack_3.png"), "Sack ab 3 auf Stufe 3")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
