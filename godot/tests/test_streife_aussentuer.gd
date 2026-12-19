extends SceneTree
## Streifenalarm nur für offene Außentüren und Außenfenster: Türen im Gebäude lösen keinen Alarm aus.
var _fails := 0


func _init() -> void:
	var s := Sim.create(GameData.TARGETS["kuriositaet"], [], {}, GameData.car_now("limo", 85.0))
	# Eingangstür liegt an der Außenwand, Mitteltür zwischen zwei Innenräumen
	_check(s.ist_aussentuer(Vector2i(7, 10)), "Eingangstür ist Außentür")
	_check(not s.ist_aussentuer(Vector2i(10, 6)), "Mitteltür ist keine Außentür")
	# Eine Innentür, offen seit weit mehr als der Schonfrist, löst keine Streife aus
	s.time = 600.0
	s.open_cells[Vector2i(10, 6)] = true
	s.open_since[Vector2i(10, 6)] = 0.0
	_check(not s._offen_zu_lange(), "Innentür offen seit 600 s: keine Streife")
	s.open_cells.clear()
	s.open_cells[Vector2i(7, 10)] = true
	s.open_since[Vector2i(7, 10)] = 0.0
	_check(s._offen_zu_lange(), "Außentür offen seit 600 s: Streife")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
