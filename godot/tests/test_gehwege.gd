extends SceneTree
## Gehwege außerhalb des Grundrisses (Schlüssel "vorplatz_rechtecke" im Ziel): liegen im Außenbereich ("o")
## und innerhalb der Karte, damit sie keine Wand und kein Gebäudefeld überdecken.
## Aufruf: godot --headless --path . --script res://tests/test_gehwege.gd
var _fails := 0


func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1


func _init() -> void:
	for id in GameData.TARGETS:
		var ziel: Dictionary = GameData.TARGETS[id]
		if not ziel.has("vorplatz_rechtecke"):
			continue
		var karte: Array = ziel.map
		for g in ziel.vorplatz_rechtecke:
			var ok: bool = g.size() == 4 and g[0] < g[2] and g[1] < g[3]
			_check(ok, "%s: Gehweg %s ist ein gültiges Rechteck" % [id, str(g)])
			if not ok:
				continue
			var innen := 0
			for y in range(g[1], g[3]):
				for x in range(g[0], g[2]):
					if y >= karte.size() or x >= String(karte[y]).length():
						continue
					if String(karte[y]).substr(x, 1) != "o":
						innen += 1
			_check(innen == 0, "%s: Gehweg %s liegt außerhalb des Gebäudes (%d Felder innen)" % [id, str(g), innen])
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
