extends SceneTree
## Treppe: die Person fliegt nicht über den Grundriss. Sie ist unten, bis die Hälfte der Zeit um ist, danach oben.
var _fails := 0
var _frames := 0


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_run()
	return false


func _run() -> void:
	var s := Sim.create(GameData.TARGETS["kuriositaet"], [], {}, GameData.car_now("limo", 85.0))
	var unten := Sim.center(Vector2i(3, 6))
	var oben := Sim.center(Vector2i(3, 16))
	var c := {"pos": unten, "started": false, "timer": 0.0, "treppe_von": unten, "treppe_ziel": Vector2i(3, 16)}
	# Start: unten
	c.started = true
	c.timer = Sim.STAIRS_TIME
	s._do_stairs(c, {}, 0.0)
	_check(Vector2(c.pos) == unten, "Zu Beginn steht die Person unten auf der Treppe")
	# Ein Viertel der Zeit: noch unten, kein Flug
	s._do_stairs(c, {}, Sim.STAIRS_TIME * 0.25 - 0.0)
	_check(Vector2(c.pos) == unten, "In der ersten Hälfte bleibt die Person unten")
	# Mehr als die Hälfte: oben
	c.timer = Sim.STAIRS_TIME * 0.5
	s._do_stairs(c, {}, 0.0)
	_check(Vector2(c.pos) == oben, "Nach der Hälfte ist die Person oben, nicht auf dem Weg dazwischen")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
