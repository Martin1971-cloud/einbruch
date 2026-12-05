extends SceneTree
## „Alles“ setzt den Grundriss zurück und bleibt zurückgesetzt, auch wenn vorher eine Fokus-Animation lief.
## Auf eine Etage oder Person fokussiert, ohne Zoom, bleibt das ganze Gebäude mit Wagen sichtbar.
## Sonst zeigt die Ansicht nach einem Klick auf eine Person weiter die Person und der Wagen liegt außerhalb.
## Aufruf: godot --headless --path . --script res://tests/test_alles_ansicht.gd
var _fails := 0
var _n := 0
var _g: GridView


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_n += 1
	if _n == 1:
		_g = GridView.new()
		_g.target = GameData.TARGETS["kiosk"]
		_g.size = Vector2(1297, 493)
		root.add_child(_g)
		_g._layout()
		_g.focus_on(Vector2(10, 2), 2.0, true)
		_g._reset_view()
		return false
	if _n == 90:
		_check(_g._pan == Vector2.ZERO, "Nach Alles bleibt die Ansicht verschoben-frei (Pan %s)" % str(_g._pan))
		_check(is_equal_approx(_g._zoom, 1.0), "Nach Alles bleibt der Zoom bei 1 (%s)" % str(_g._zoom))
		_g.focus_on(Vector2(10, 5.5), 1.0, true)
		return false
	if _n < 180:
		return false
	_check(_g._pan == Vector2.ZERO, "Etagen-Fokus bei Zoom 1 zeigt das ganze Gebäude (Pan %s)" % str(_g._pan))
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
	return false
