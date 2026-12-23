extends SceneTree
## Startfelder am Fluchtwagen: jede Person steht auf ihrem eigenen begehbaren Feld, nicht auf der Limousine.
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
	for id in ["kiosk", "kuriositaet"]:
		var target: Dictionary = GameData.TARGETS[id]
		var einstieg := Sim._v2i(target.points.fluchtwagen)
		var richtung := Sim.wagen_richtung(target)
		for n in [1, 2, 3]:
			var felder: Array = Sim.start_cells(target, n)
			var verschieden := {}
			for f in felder:
				verschieden[f] = true
			_check(felder.size() == n, "%s: %d Personen bekommen je ein Startfeld" % [id, n])
			_check(verschieden.size() == n, "%s: %d Personen stehen auf verschiedenen Feldern" % [id, n])
			var im_wagen := 0
			for f in felder:
				var vor := float(f.x - einstieg.x) * richtung.x + float(f.y - einstieg.y) * richtung.y
				var quer := float(f.x - einstieg.x) * richtung.y + float(f.y - einstieg.y) * richtung.x
				if f != einstieg and vor >= 1.0 and vor <= 4.0 and is_zero_approx(quer):
					im_wagen += 1
			_check(im_wagen == 0, "%s: kein Startfeld liegt auf der Limousine" % id)
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
