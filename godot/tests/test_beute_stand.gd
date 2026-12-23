extends SceneTree
## Beutestand in Planung und Ausführung: Stückzahl, Wert je Ermittlungsstufe, wer trägt was,
## Kilogramm gegen die Zuladung, und "noch übrig" nur bei genauer Kenntnis. Dekoobjekte zählen nicht.
## Aufruf: godot --headless --path . --script res://tests/test_beute_stand.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	if not cond:
		print("  FAIL " + label)
		_fails += 1


func _ziel() -> Dictionary:
	return {"loot": [
		{"id": "a", "value": 1000, "weight": 2.0},
		{"id": "b", "value": 2000, "weight": 3.5},
		{"id": "c", "value": 3000, "weight": 4.0},
		{"id": "deko", "value": 0, "leer": true},
	]}


func _init() -> void:
	var ziel := _ziel()
	var namen := {"teo": "Teodor", "ilja": "Ilja"}
	# Genaue Kenntnis: Stufe 2, zwei von drei Stück
	var t2 := GameData.beute_text(ziel, {"a": "teo", "b": "ilja"}, 2, namen, 20.0)
	_check(t2 == "Beute 2 von 3 · 3.000 € von 6.000 € · noch 1 übrig · 5.5 von 20 kg · noch 14.5 kg frei  |  Teodor 1 (1.000 €), Ilja 1 (2.000 €)", "Stufe 2 mit Rest: %s" % t2)
	# Alles eingesammelt, auch über mehrere Personen
	var alle := GameData.beute_text(ziel, {"a": "teo", "b": "ilja", "c": "teo"}, 2, namen, 20.0)
	_check(alle == "Beute 3 von 3 · 6.000 € von 6.000 € · alles eingesammelt · 9.5 von 20 kg · noch 10.5 kg frei  |  Teodor 2 (4.000 €), Ilja 1 (2.000 €)", "Stufe 2 komplett: %s" % alle)
	# Stufe 0: Wert als Spanne, kein "noch übrig"
	var t0 := GameData.beute_text(ziel, {"a": "teo", "b": "ilja"}, 0, namen, 20.0)
	_check(t0 == "Beute 2 · 2.000 – 4.000 € von 4.000 – 8.000 € · 5.5 von 20 kg · noch 14.5 kg frei  |  Teodor 1 (1.000 – 1.000 €), Ilja 1 (1.000 – 3.000 €)", "Stufe 0 ohne Gesamtzahl: %s" % t0)
	# Stufe 0 verrät die Gesamtzahl nicht
	_check(not t0.contains("von 3"), "Stufe 0 ohne Gesamtzahl")
	# Nichts genommen: keine Personenzeile
	var leer := GameData.beute_text(ziel, {}, 2, namen, 20.0)
	_check(leer == "Beute 0 von 3 · 0 € von 6.000 € · noch 3 übrig · 0.0 von 20 kg · noch 20.0 kg frei", "nichts genommen: %s" % leer)
	# Stufe 1 ohne Rest-Zeile
	var t1 := GameData.beute_text(ziel, {"c": "ilja"}, 1, namen, 20.0)
	_check(not t1.contains("übrig") and t1.contains("Ilja 1"), "Stufe 1 ohne Rest: %s" % t1)
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
