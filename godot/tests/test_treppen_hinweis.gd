extends SceneTree
## Jede Treppe nennt an ihrem oberen Ende das obere und am unteren Ende das untere Stockwerk, je einmal.
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var ziel: Dictionary = GameData.TARGETS["kuriositaet"]
	for etage in [0, 1]:
		var h: Array = GridZeichnung.treppen_hinweise(ziel, etage)
		_check(h.size() == 2, "Etage %d: eine Treppe, zwei Beschriftungen (%d)" % [etage, h.size()])
		if h.size() == 2:
			_check(h[0].text == "OG" and h[1].text == "EG" and h[0].cell.y < h[1].cell.y, "Etage %d: oben OG, unten EG" % etage)
	_check(GridZeichnung.treppen_hinweise(GameData.TARGETS["kiosk"], 0).is_empty(), "Kiosk ohne Etagen: kein Hinweis")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
