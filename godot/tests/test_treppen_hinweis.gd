extends SceneTree
## Jede Treppe der gezeigten Etage zeigt, auf welche Etage sie führt. Das Ziel "Kuriositätenladen" hat zwei Treppenpaare.
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var ziel: Dictionary = GameData.TARGETS["kuriositaet"]
	var eg: Array = GridZeichnung.treppen_hinweise(ziel, 0)
	var og: Array = GridZeichnung.treppen_hinweise(ziel, 1)
	_check(eg.size() == 2, "Erdgeschoss: zwei Treppenfelder mit Hinweis (%d)" % eg.size())
	_check(og.size() == 2, "Obergeschoss: zwei Treppenfelder mit Hinweis (%d)" % og.size())
	if eg.size() == 2:
		_check(eg[0].cell == Vector2i(3, 5) and eg[0].text == "→ OG", "EG-Treppe (3,5) zeigt nach OG")
	if og.size() == 2:
		_check(og[0].cell == Vector2i(3, 15) and og[0].text == "→ EG", "OG-Treppe (3,15) zeigt nach EG")
	_check(GridZeichnung.treppen_hinweise(GameData.TARGETS["kiosk"], 0).is_empty(), "Kiosk ohne Etagen: kein Hinweis")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
