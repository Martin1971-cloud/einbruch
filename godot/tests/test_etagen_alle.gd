extends SceneTree
## Eingestiegene bleiben unsichtbar. Ansicht "Alle": EG und OG liegen nebeneinander, die OG-Beute wandert mit, und beim Zurückschalten
## auf eine Etage stehen alle Teile wieder gestapelt wie im Spiel.
## Aufruf: xvfb-run godot --path . --script res://tests/test_etagen_alle.gd
var _fails := 0
var _f := 0
var _main: Node
var _ex: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _initialize() -> void:
	root.size = Vector2i(1920, 1080)


func _find(n: Node, m: String) -> Node:
	if n.has_method(m):
		return n
	for c in n.get_children():
		var r := _find(c, m)
		if r != null:
			return r
	return null


func _pruefe() -> void:
	var beute: Node3D = _ex._auf_platte["pergamente"]  # liegt auf einer Platte, hat kein Icon
	var zugeordnet := 0
	for n in _ex._etagen_versatz:
		if _ex._etagen_versatz[n] == 1:
			zugeordnet += 1
	_check(zugeordnet > 0, "OG-Teile sind der Etage zugeordnet (%d)" % zugeordnet)
	var y_gestapelt: float = beute.position.y
	var hub: Vector3 = _ex._lift_for_floor(1)
	_ex._on_floor_pick("alle")
	_check(_ex._alle_ansicht, "Alle schaltet die Ansicht um")
	var x_alle := beute.position.x
	var y_alle := beute.position.y
	_check(x_alle > float(_ex._bx1) + 1.0, "OG-Beute steht rechts neben dem EG (x %.2f)" % x_alle)
	_check(absf(y_alle - (y_gestapelt - hub.y)) < 0.01, "OG-Beute liegt in der Alle-Ansicht ohne Etagenhub auf ihrer Platte (y %.2f)" % y_alle)
	_ex._on_floor_pick("eg")
	_check(not _ex._alle_ansicht, "EG schaltet zurück auf gestapelt")
	_check(beute.position.y > 2.0, "OG-Beute ist nach dem Zurückschalten wieder oben (y %.2f)" % beute.position.y)
	_check(beute.position.x < float(_ex._bx1) + 1.0, "OG-Beute liegt wieder über dem EG (x %.2f)" % beute.position.x)
	_pruefe_eingestiegen()
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


## Wer im Wagen sitzt, bleibt in jeder Etagenansicht unsichtbar; wer draußen ist, bleibt sichtbar.
func _pruefe_eingestiegen() -> void:
	var drin: Dictionary = _ex.sim.crew[0]
	var draussen: Dictionary = _ex.sim.crew[1]
	_ex._on_floor_pick("eg")
	var og_teile: Array = _ex._static_floor.keys().filter(func(n): return _ex._static_floor[n] == 1)
	_check(not og_teile.is_empty() and og_teile.all(func(n): return not n.visible), "EG blendet das OG auch bei Pause aus")
	_ex._on_floor_pick("og")
	_check(og_teile.all(func(n): return n.visible), "OG ist nach der Wahl auch bei Pause zu sehen")
	_check(_ex._paint_nodes["portraet"].visible, "Gemälde im OG ist nach der Wahl auch bei Pause zu sehen")
	var og_lampen: Array = og_teile.filter(func(n): return n is OmniLight3D)
	_check(not og_lampen.is_empty() and og_lampen.all(func(n): return not n.shadow_enabled), "OG hat eigene Lampen ohne Schattenwurf")
	_ex._on_floor_pick("eg")
	_check(og_lampen.all(func(n): return not n.visible), "Lampen des OG leuchten nicht ins EG")
	_ex._on_floor_pick("og")
	drin.im_auto = true
	for etage in ["eg", "og", "alle", "folgen"]:
		_ex._on_floor_pick(etage)
		_ex._sync()
		_check(not _ex._crew_nodes[drin.id].visible, "Eingestiegene Person ist unsichtbar (%s)" % etage)
	_ex._on_floor_pick("eg")
	_ex._sync()
	_check(_ex._crew_nodes[draussen.id].visible, "Person vor dem Wagen bleibt sichtbar")

func _process(_d: float) -> bool:
	_f += 1
	var G = root.get_node("/root/Game")
	if _f == 2:
		G.reset()
		var cfg := {"target": GameData.TARGETS.kuriositaet, "team": [GameData.driver_by_id("otto"), GameData.driver_by_id("rosa")], "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false}
		G.ausfuehrung_cfg = cfg
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("execution", {"config": cfg})
		return false
	if _f == 3:
		_ex = _find(_main, "_refresh_ui")
		_ex.paused = true
		_pruefe()
		return true
	return false
