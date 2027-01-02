extends SceneTree
## Maße und Ausrichtung der Einrichtung im Kiosk, geprüft im gebauten Raum: jedes Möbelmodell steht auf dem Boden
## oder auf der Theke, bleibt unter der Wandhöhe und liegt nicht in einer Wand. Die Kasse hat ihre Höhe aus
## OBJEKT_HOEHE. Ein Stuhl der Dekoliste zeigt in die Richtung, die dort steht.
## Aufruf: xvfb-run godot --path . --script res://tests/test_objekt_masse.gd
var _fails := 0
var _f := 0
var _main: Node
var _ex: Node

const WAND_CODES := ["W", "D", "F"]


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
	var wand_hoch: float = preload("res://scripts/screens/execution_grund.gd").WALL_H
	var moebel: Array = _main.find_children("*", "Node3D", true, false).filter(func(n): return n.has_meta("moebel"))
	_check(not moebel.is_empty(), "Möbel gefunden (%d), Prüfung ist nicht leer" % moebel.size())
	for m in moebel:
		_pruefe_stueck(m, wand_hoch)
	_pruefe_kasse_auf_theke(moebel)
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


## Die Kasse steht obenauf, sie steckt nicht in der Theke.
func _pruefe_kasse_auf_theke(moebel: Array) -> void:
	var oben := func(typ: String, fuss: bool) -> float:
		var m: Node3D = moebel.filter(func(n): return n.get_meta("moebel") == typ)[0]
		var box: AABB = m.transform * _ex._modell_box(m)
		return box.position.y if fuss else box.end.y
	var platte: float = oben.call("theke", false)
	var fuss: float = oben.call("kasse", true)
	_check(absf(fuss - platte) < 0.03, "kasse: steht auf der Theke (Fuß %.2f m, Platte %.2f m)" % [fuss, platte])


func _pruefe_stueck(m: Node3D, wand_hoch: float) -> void:
	var typ: String = m.get_meta("moebel")
	var box: AABB = m.transform * _ex._modell_box(m)
	_check(box.position.y >= 0.05, "%s: steht auf dem Boden oder auf der Theke (Fuß %.2f m)" % [typ, box.position.y])
	_check(box.end.y <= wand_hoch, "%s: unter der Wandhöhe (%.2f m von %.1f m)" % [typ, box.end.y, wand_hoch])
	var mitte := box.get_center()
	# Flaches an der Wand (Aushang, Bild) liegt im Feld der Wand, aber vor ihrer sichtbaren Fläche
	var pruefpunkt := Vector2(mitte.x, mitte.z)
	if GameData.MOEBEL_MODELL[typ].get("haengt", 0.0) > 0.0:
		pruefpunkt += Vector2(GebaeudeMoebel.RICHTUNG[str(m.get_meta("blick"))]) * (1.0 - _ex.WAND_DICKE_3D) * 0.5
	var sub := Vector2i((pruefpunkt * Sim.SUB).floor())
	_check(not (_ex.sim.ftile(sub) in WAND_CODES), "%s: liegt nicht in einer Wand" % typ)
	if GameData.MOEBEL_MODELL[typ].get("wand", false):
		# Gleich hinter dem Rücken (Luft bis zur Wandfläche plus eine Handbreit) liegt die Wand
		var hinten := -Vector2(GebaeudeMoebel.RICHTUNG[str(m.get_meta("blick"))])
		var halb := (box.size.x if hinten.x != 0.0 else box.size.z) * 0.5
		var dahinter: Vector2 = Vector2(mitte.x, mitte.z) + hinten * (halb + (1.0 - _ex.WAND_DICKE_3D) * 0.5 + 0.08)
		_check(_ex.sim.ftile(Vector2i((dahinter * Sim.SUB).floor())) in WAND_CODES, "%s: steht mit dem Rücken an der Wand" % typ)
	if typ == "kasse":
		_check(absf(box.size.y - GameData.OBJEKT_HOEHE.kasse) < 0.02, "kasse: Höhe %.2f m (Soll %.2f m)" % [box.size.y, GameData.OBJEKT_HOEHE.kasse])
	if typ == "stuhl":
		for d in GameData.DEKO.get("kiosk", []):
			var r: Array = d.rect
			var stelle := Vector2(float(r[0]) + float(r[2]), float(r[1]) + float(r[3])) * 0.5 / float(Sim.SUB)
			if d.kind == "stuhl" and stelle.distance_to(Vector2(mitte.x, mitte.z)) < 0.3:
				_check(m.get_meta("blick") == str(d.get("blick", "west")), "stuhl: zeigt nach %s wie in der Liste" % d.get("blick", "west"))


func _process(_d: float) -> bool:
	_f += 1
	var G = root.get_node("/root/Game")
	if _f == 2:
		G.reset()
		var cfg := {"target": GameData.TARGETS.kiosk, "team": [], "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false}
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
