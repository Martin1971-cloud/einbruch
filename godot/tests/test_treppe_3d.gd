extends SceneTree
## Treppe im 3D-Grundriss. In jeder Etage steht je Treppe ein Bild: sein Fuß liegt auf dem Boden, seine Spitze auf der
## Decke der Etage (LEVEL_H). Die Decke wird nicht gezeichnet, sie ist nur die Höhe, auf die die Prüfung zielt.
## Aufruf: godot --headless --path . --script res://tests/test_treppe_3d.gd
var _main: Node
var _frames := 0
var _fails := 0
var _ziele: Array = []
var _index := 0
var _ex: Node = null

func _init() -> void:
	for id in GameData.TARGETS:
		if GameData.TARGETS[id].has("fine") and _hat_treppe(GameData.TARGETS[id]):
			_ziele.append(id)

func _hat_treppe(t: Dictionary) -> bool:
	for r in Sim.fine_spec(t).paint:
		if String(r[4]) == "T":
			return true
	return false

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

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
		var cfg := {"target": GameData.TARGETS[z], "team": [], "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false, "hehler": "allround"}
		G.ausfuehrung_cfg = cfg
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("execution", {"config": cfg})
		_ex = _main.current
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

## Alle Knoten mit einem Bild aus der Szene einsammeln: Flächen (MeshInstance3D) oder stehende Bilder (Sprite3D).
func _bild_knoten(knoten: Node, pfad: String, ergebnis: Array) -> Array:
	if knoten is MeshInstance3D and knoten.material_override is StandardMaterial3D:
		var m := knoten.material_override as StandardMaterial3D
		if m.albedo_texture != null and m.albedo_texture.resource_path == pfad:
			ergebnis.append(knoten)
	if knoten is Sprite3D and knoten.texture != null and knoten.texture.resource_path == pfad:
		ergebnis.append(knoten)
	for k in knoten.get_children():
		_bild_knoten(k, pfad, ergebnis)
	return ergebnis

func _pruefe() -> void:
	var z: String = _ziele[_index]
	var t: Dictionary = GameData.TARGETS[z]
	var eg := 0
	var og := 0
	# Eine Treppe besteht aus aufeinanderfolgenden Feldern; gezählt wird je Treppe, am ersten Feld
	var felder := {}
	for r in Sim.fine_spec(t).paint:
		if String(r[4]) == "T":
			felder[Vector2i(floori(float(r[0]) / Sim.SUB), floori(float(r[1]) / Sim.SUB))] = true
	for f in felder:
		if felder.has(f + Vector2i(0, -1)):
			continue
		if _ex._floor_idx_z(float(f.y) + 0.5) == 0:
			eg += 1
		else:
			og += 1
	var stehend := _bild_knoten(_ex, GameData.TREPPE_FREISTELLER_BILD, [])
	var abgang := _bild_knoten(_ex, GameData.TREPPE_ABGANG_BILD, [])
	_check(stehend.size() == eg, "%s: %d Treppenfelder im EG, %d stehende Treppenbilder" % [z, eg, stehend.size()])
	_check(abgang.size() == og, "%s: %d Treppenfelder im OG, %d Abgangsbilder" % [z, og, abgang.size()])
	for sp: Sprite3D in stehend:
		var h: float = float(sp.texture.get_height()) * sp.pixel_size
		var fuss: float = sp.global_position.y - h * 0.5
		var spitze: float = sp.global_position.y + h * 0.5
		_check(absf(fuss - ExecWelt.BODEN_OBEN) < 0.01, "%s: Treppenbild steht bei %.2f m auf dem Boden (%.2f m)" % [z, fuss, ExecWelt.BODEN_OBEN])
		_check(absf(spitze - ExecWelt.LEVEL_H) < 0.01, "%s: Treppenspitze bei %.2f m, Decke bei %.2f m" % [z, spitze, ExecWelt.LEVEL_H])
	for f in abgang:
		_check((f as Node3D).global_transform.basis.z.y > 0.0, "%s: Abgangsbild liegt mit der Vorderseite nach oben" % z)
