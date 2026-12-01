extends SceneTree
## Tresor: der geschlossene Korpus und die Tür bleiben stehen, bis die Tür ganz offen ist.
## Erst dann ersetzt die offene Ansicht beides, sonst ist der Tresor doppelt zu sehen.
## Aufruf: godot --headless --path . --script res://tests/test_tresor_offen.gd
var _frames := 0
var _fails := 0
const ZIEL := -PI * 0.62


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _initialize() -> void:
	_check(not GameData.tresor_fertig_offen(false, 0.0, 0.0), "geschlossen: offene Ansicht bleibt aus")
	_check(not GameData.tresor_fertig_offen(true, 0.0, ZIEL), "Tür öffnet sich: Korpus bleibt sichtbar")
	_check(not GameData.tresor_fertig_offen(true, ZIEL * 0.5, ZIEL), "Tür mitten in der Bewegung: Korpus bleibt sichtbar")
	_check(GameData.tresor_fertig_offen(true, ZIEL, ZIEL), "Tür ganz offen: offene Ansicht ersetzt Korpus und Tür")
	_check(not GameData.tresor_fertig_offen(false, ZIEL, 0.0), "Tür schließt sich wieder: offene Ansicht aus")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
