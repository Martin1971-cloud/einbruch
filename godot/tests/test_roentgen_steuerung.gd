extends SceneTree
## Röntgen-Kreis: jede Wand bekommt die Position der ersten Figur des Teams, und die Position folgt der Figur.
## Ohne diese Steuerung bliebe der Kreis an einer festen Stelle stehen.
## Aufruf: godot --headless --path . --script res://tests/test_roentgen_steuerung.gd
var _main: Node
var _frames := 0
var _fails := 0
var _ziele := ["kuriositaet", "kiosk"]
var _index := 0
var _ex: Node = null

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

## Erste Figur des Teams, mit Handschuhen wie im Spiel.
func _team() -> Array:
	for c in GameData.CREW:
		if c.id == "teo":
			var d: Dictionary = c.duplicate(true)
			d["gear"] = ["gloves"]
			return [d]
	return []

func _process(_d: float) -> bool:
	_frames += 1
	if _ex == null:
		if _frames % 4 != 1:
			return false
		if _index >= _ziele.size():
			print("Ergebnis: %d Fehler" % _fails)
			quit(1 if _fails > 0 else 0)
			return true
		var G = root.get_node("/root/Game")
		G.reset()
		var z: String = _ziele[_index]
		var cfg := {"target": GameData.TARGETS[z], "team": _team(), "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false, "hehler": "allround"}
		G.ausfuehrung_cfg = cfg
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("execution", {"config": cfg})
		_ex = _main.current
		_ex.paused = true
		_frames = 0
		return false
	if _frames < 4:
		return false
	_pruefe()
	_index += 1
	_ex = null
	_main.queue_free()
	_main = null
	return false

## Zeigt das Material auf die Position? Ein fehlender Wert zählt als falsch, nicht als Skriptfehler.
func _zeigt_auf(m: Material, pos: Vector3) -> bool:
	var wert = (m as ShaderMaterial).get_shader_parameter("spieler_pos")
	return wert is Vector3 and (wert as Vector3).is_equal_approx(pos)

func _pruefe() -> void:
	var z: String = _ziele[_index]
	var mats: Array = _ex._roentgen_mats
	_check(mats.size() > 0, "%s: Röntgen-Wände vorhanden (%d)" % [z, mats.size()])
	var figur_id: String = _ex.sim.crew[0].id
	# Startposition: alle Wände zeigen auf die Figur
	_ex._sync()
	var figur: Node3D = _ex._crew_nodes[figur_id]
	var falsch := 0
	for m in mats:
		if not _zeigt_auf(m, figur.position):
			falsch += 1
	_check(falsch == 0, "%s: alle Wände zeigen auf die Figur am Start (%d falsch)" % [z, falsch])
	# Bewegung: die Figur geht weiter, die Wände ziehen mit
	var neu := Vector2(9.5, 5.5)
	_ex.sim.crew[0].pos = neu * Sim.SUB
	_ex._sync()
	figur = _ex._crew_nodes[figur_id]
	falsch = 0
	for m in mats:
		if not _zeigt_auf(m, figur.position):
			falsch += 1
	_check(falsch == 0, "%s: Wände folgen der Figur nach der Bewegung (%d falsch)" % [z, falsch])
	_check(figur.position.is_equal_approx(_ex._L(Vector3(neu.x, 0.0, neu.y))), "%s: Figur steht nach der Bewegung am neuen Feld" % z)
