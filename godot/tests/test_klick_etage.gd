extends SceneTree
## Klicks auf die verdeckte Etage zählen nicht: nur die Zeilen der gezeigten Etage sind anklickbar.
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var g := GridView.new()
	g.target = GameData.TARGETS["kuriositaet"]
	g.view_floor = 0
	_check(g._zeile_gezeigt(5), "EG gezeigt: Zeile 5 (EG) ist anklickbar")
	_check(not g._zeile_gezeigt(15), "EG gezeigt: Zeile 15 (OG) ist nicht anklickbar")
	g.view_floor = 1
	_check(not g._zeile_gezeigt(5), "OG gezeigt: Zeile 5 (EG) ist nicht anklickbar")
	_check(g._zeile_gezeigt(15), "OG gezeigt: Zeile 15 (OG) ist anklickbar")
	g.alle_etagen = true
	g.view_floor = 0
	_check(g._zeile_gezeigt(15), "Alle Etagen: auch die verdeckte Etage ist anklickbar")
	g.alle_etagen = false
	g.target = GameData.TARGETS["kiosk"]
	g.view_floor = -1
	_check(g._zeile_gezeigt(3), "Kiosk ohne Etagen: jede Zeile ist anklickbar")
	print("Fehler: %d" % _fails)
	g.free()
	quit(1 if _fails > 0 else 0)
