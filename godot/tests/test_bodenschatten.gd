extends SceneTree
## Schattenregel: alles, was steht (Möbel, Tresor, Vitrinen, Figuren), hat denselben Bodenschatten in dieselbe
## Richtung und mit derselben Länge. Sichtbare Leuchten werfen zusätzlich weiche Schatten, Raumlampen und Mond keine.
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
	var lampen: Array = alle.filter(func(n): return n is OmniLight3D and n.light_color.is_equal_approx(Color(1.0, 0.72, 0.42)))
	var sichtbare: int = welt.moebel_lichter(GameData.DEKO.get(tid, [])).size()
	var werfen := lampen.filter(func(n): return n.shadow_enabled).size()
	_check(lampen.size() == ziel.get("lichter", []).size() + sichtbare and werfen == sichtbare, "%s: %d Lampen, Schatten nur von den %d sichtbaren Leuchten" % [tid, lampen.size(), sichtbare])
	_check(alle.filter(func(n): return n is DirectionalLight3D).all(func(n): return not n.shadow_enabled), "%s: das Mondlicht wirft keinen Schatten" % tid)
	var figuren: Array = welt._crew_nodes.values() + welt._guard_nodes.values()
	_check(figuren.all(func(f): return f.get_children().any(func(k): return k.has_meta("stand"))), "%s: jede Figur hat ihren Schatten" % tid)
	var vitrinen: int = alle.filter(func(n): return n.name.begins_with("Glasdeckel")).size()
	var tresore: int = welt._teil_zu.size()
	_check(schatten.size() >= figuren.size() + vitrinen + tresore, "%s: Schatten für %d Figuren, %d Vitrinen, %d Tresore" % [tid, figuren.size(), vitrinen, tresore])
	welt.free()


## Standmitte, auf die sich der Versatz bezieht. Angehobene Stockwerke verschieben den Knoten samt Stand.
func _stand(s: Node3D) -> Vector3:
	var stand: Vector3 = s.get_meta("stand")
	var lift := s.position - stand - Vector3(GameData.SCHATTEN_VERSATZ.x, 0.004, GameData.SCHATTEN_VERSATZ.y)
	return stand + Vector3(0.0, lift.y, lift.z) if absf(lift.y - ExecGrund.LEVEL_H) < 0.001 else stand
