extends SceneTree
## Schattenregel: alles, was steht (Möbelbilder, Tresor, 3D-Möbel, Figuren), hat denselben Bodenschatten in dieselbe
## Richtung und mit derselben Länge. Keine Lichtquelle wirft eigene Schatten.
## Aufruf: godot --headless --path . --script res://tests/test_bodenschatten.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	for tid in GameData.ORDER:
		_pruefe(tid)
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _pruefe(tid: String) -> void:
	var ziel: Dictionary = GameData.TARGETS[tid]
	var auto: Dictionary = GameData.CARS["limo"].duplicate(true)
	auto["eta"] = float(auto.eta_base)
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	welt.cfg = {"target": ziel, "team": [GameData.CREW[0].duplicate(true)], "car": auto}
	welt.sim = Sim.create(ziel, welt.cfg.team, {}, auto)
	root.add_child(welt)
	welt._build_world()
	var alle: Array = welt.find_children("*", "Node3D", true, false)
	var schatten: Array = alle.filter(func(n): return n.has_meta("stand"))
	var soll := Vector3(GameData.SCHATTEN_VERSATZ.x, 0.004, GameData.SCHATTEN_VERSATZ.y)
	_check(not schatten.is_empty() and schatten.all(func(s): return (s.position - _stand(s)).distance_to(soll) < 0.001), "%s: %d Schatten, alle in dieselbe Richtung und gleich lang" % [tid, schatten.size()])
	var werfer: Array = alle.filter(func(n): return n is Light3D and n.shadow_enabled)
	_check(werfer.is_empty(), "%s: keine Lichtquelle wirft eigene Schatten (%d)" % [tid, werfer.size()])
	var bilder: Array = alle.filter(func(n): return n.has_meta("mit_schatten"))
	var figuren: Array = welt._crew_nodes.values() + welt._guard_nodes.values()
	_check(figuren.all(func(f): return f.get_children().any(func(k): return k.has_meta("stand"))), "%s: jede Figur hat ihren Schatten" % tid)
	var modelle: int = alle.filter(func(n): return n.name.begins_with("Glasdeckel")).size()
	_check(schatten.size() >= bilder.size() + figuren.size() + modelle, "%s: Schatten für %d Bilder, %d Figuren, %d Vitrinen" % [tid, bilder.size(), figuren.size(), modelle])
	welt.free()


## Standmitte, auf die sich der Versatz bezieht. Angehobene Stockwerke verschieben den Knoten samt Stand.
func _stand(s: Node3D) -> Vector3:
	var stand: Vector3 = s.get_meta("stand")
	var lift := s.position - stand - Vector3(GameData.SCHATTEN_VERSATZ.x, 0.004, GameData.SCHATTEN_VERSATZ.y)
	return stand + Vector3(0.0, lift.y, lift.z) if absf(lift.y - ExecGrund.LEVEL_H) < 0.001 else stand
