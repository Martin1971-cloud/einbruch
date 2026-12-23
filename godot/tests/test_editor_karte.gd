extends SceneTree
## Die Karte eines Gebäudes ergibt dieselben Felder wie die gespeicherte Zeichnung (Feld für Feld).
## Aufruf: godot --headless --path . --script res://tests/test_editor_karte.gd
var _fails := 0


func _init() -> void:
	for name in DirAccess.get_files_at("res://gebaeude"):
		if not name.ends_with(".json"):
			continue
		var daten := GebaeudeDatei.lade("res://gebaeude/" + name)
		if not daten.has("map"):
			print("  ok   %s: ohne Karte, nichts zu prüfen" % name)
			continue
		var aus_karte := _feldbild(GebaeudeDatei.paint_aus_karte(daten.map))
		var aus_zeichnung := _feldbild(daten.fine.paint)
		var gleich := aus_karte == aus_zeichnung
		print(("  ok   " if gleich else "  FAIL ") + "%s: Karte und Zeichnung stimmen überein" % name)
		if not gleich:
			_fails += 1
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Zeichnung als Feldbild: je Feld das Zeichen der Rechtecke (spätere überschreiben frühere).
func _feldbild(paint: Array) -> Dictionary:
	var bild := {}
	for r in paint:
		for y in range(int(r[1]) / 16, ceili(float(r[3]) / 16.0)):
			for x in range(int(r[0]) / 16, ceili(float(r[2]) / 16.0)):
				bild[Vector2i(x, y)] = str(r[4])
	return bild
