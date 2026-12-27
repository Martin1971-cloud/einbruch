extends SceneTree
## 3D-Fenster aus dem Modell: der Flügel füllt die Öffnung von der Brüstung bis zum Sturz und die Feldbreite entlang der Wand.
## Eine senkrechte Wand bekommt dieselbe Form, nur um 90 Grad gedreht. Das Glas ist ein eigener Knoten mit beiden Scheiben.
## Aufruf: godot --headless --path . --script res://tests/test_fenster_3d.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


## Weltgrenzen aller Netze unter dem Knoten: [min, max].
func _grenzen(knoten: Node3D) -> Array:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for n: Node in knoten.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		lo = lo.min(box.position)
		hi = hi.max(box.end)
	return [lo, hi]


# Erst im laufenden Baum: vorher sind neu hinzugefügte Knoten nicht im Baum (Glas ließe sich nicht umhängen)
var _gestartet := false

func _process(_delta: float) -> bool:
	if _gestartet:
		return false
	_gestartet = true
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	# Im Baum, damit das Glas beim Einhängen seine Weltlage behält
	get_root().add_child(welt)

	# Waagerechte Wand (Fenster entlang x): ein Feld breit
	var glas: Node3D = welt._fenster_modell(Vector3.ZERO, true, Vector3(1.0, 0.1, 0.25))
	_check(glas.get_child_count() == 2, "waagerecht: Glasknoten enthält beide Scheiben")
	var g: Array = _grenzen(glas.get_parent())
	var lo: Vector3 = g[0]
	var hi: Vector3 = g[1]
	_check(absf(lo.y - GameData.FENSTER_BRUSTHOEHE) < 0.001, "waagerecht: Fenster beginnt an der Brüstung")
	_check(absf(hi.y - GameData.FENSTER_STURZHOEHE) < 0.001, "waagerecht: Fenster endet am Sturz")
	_check(absf(lo.x + 0.5) < 0.001 and absf(hi.x - 0.5) < 0.001, "waagerecht: Fenster füllt das Feld entlang der Wand")
	glas.get_parent().free()

	# Senkrechte Wand (Fenster entlang z): dieselbe Höhe, Ausdehnung entlang z
	glas = welt._fenster_modell(Vector3.ZERO, false, Vector3(0.25, 0.1, 1.0))
	g = _grenzen(glas.get_parent())
	lo = g[0]
	hi = g[1]
	_check(absf(lo.y - GameData.FENSTER_BRUSTHOEHE) < 0.001 and absf(hi.y - GameData.FENSTER_STURZHOEHE) < 0.001, "senkrecht: gleiche Höhe wie waagerecht")
	_check(absf(lo.z + 0.5) < 0.001 and absf(hi.z - 0.5) < 0.001, "senkrecht: Fenster füllt das Feld entlang der Wand")
	glas.get_parent().free()

	# Die ganze Fensterstelle: außer Wand, Rahmen und Scheiben steht nichts Leuchtendes oder Undurchsichtiges davor
	var vorher: Array = welt.get_children()
	welt.cfg = {"target": GameData.TARGETS["kuriositaet"]}
	welt.sim = Sim.create(GameData.TARGETS["kuriositaet"], [], {}, GameData.CARS["limo"].duplicate(true).merged({"eta": 60.0}))
	welt._aussen_spec = Sim.fine_spec(welt.cfg.target)
	welt._aussen_g = welt._aussen_gitter(welt._aussen_spec)
	welt._baue_fenster([0, 0, 1, 1], Rect2(0, 0, 1, 1))
	var platten := 0
	for n: Node in welt.get_children():
		if n in vorher or not n is MeshInstance3D or not (n as MeshInstance3D).material_override is StandardMaterial3D:
			continue
		var mat := (n as MeshInstance3D).material_override as StandardMaterial3D
		platten += 1 if mat.emission_enabled else 0
	_check(platten == 0, "keine leuchtende Platte vor dem Fenster (%d)" % platten)

	get_root().remove_child(welt)
	welt.free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
	return false
