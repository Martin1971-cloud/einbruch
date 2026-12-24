extends SceneTree
## Ein Bild hängt frei: es wird ohne Werkzeug und ohne Öffnen genommen. Ist es gesichert, gibt es dabei Alarm.
## Außerdem laufen die Beispielpläne der Testhilfe ohne fehlgeschlagenen Schritt durch.
## Aufruf: godot --headless --path godot --script res://tests/test_bild_nehmen.gd
var _fails := 0
var _f := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_f += 1
	if _f < 3:
		return false
	for ziel in GameData.BEISPIELPLAENE:
		_pruefe_beispiel(ziel)
	_pruefe_bild()
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
	return true


func _team() -> Array:
	return GameData.CREW.filter(func(c): return c.id in ["teo", "ilja"]).map(func(c): return c.duplicate(true))


func _lauf(target: Dictionary, plaene: Dictionary) -> Dictionary:
	var team := _team()
	var start := Sim.start_cells(target, team.size())
	for i in range(team.size()):
		team[i]["start"] = start[i]
		team[i]["tools"] = ["lockpick"]
	return Sim.preview(target, team, plaene, {"eta": 0.0, "zuladung": 100.0})


func _fehler(res: Dictionary) -> Array:
	var out: Array = []
	for id in res.segments:
		out.append_array(res.segments[id].filter(func(s): return s.fail != "").map(func(s): return s.msg + s.fail))
	return out


func _pruefe_beispiel(ziel: String) -> void:
	var fehler := _fehler(_lauf(GameData.TARGETS[ziel], GameData.BEISPIELPLAENE[ziel].duplicate(true)))
	_check(fehler.is_empty(), "Beispielplan %s läuft ohne Fehler %s" % [ziel, fehler])


func _pruefe_bild() -> void:
	var target: Dictionary = GameData.TARGETS["kuriositaet"].duplicate(true)
	var plan: Array = GameData.BEISPIELPLAENE.kuriositaet.teo.slice(0, 3)
	plan.append_array([{"t": "MOVE", "cell": [6, 4]}, {"t": "MOVE", "cell": [6, 3]}, {"t": "TAKE", "loot": "landschaft"}])
	var res := _lauf(target, {"teo": plan})
	_check(_fehler(res).is_empty(), "Das Bild wird ohne Werkzeug und Öffnen genommen %s" % [_fehler(res)])
	_check(float(res.alarm_time) < 0.0, "Ungesichert gibt es keinen Alarm")
	target["panel"] = {"id": "panel", "name": "Alarmanlage", "pos": [9, 8], "res": 1.0, "cplx": 1.0}
	target["gesichert"] = ["landschaft"]
	res = _lauf(target, {"teo": plan})
	_check(float(res.alarm_time) >= 0.0, "Ein gesichertes Bild löst beim Nehmen Alarm aus")
