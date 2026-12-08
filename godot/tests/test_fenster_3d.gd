extends SceneTree
## 3D-Fenster: die vier Rahmenleisten füllen die Öffnung von der Brüstung bis zum Sturz und die Feldbreite entlang der Wand.
## Eine senkrechte Wand bekommt dieselbe Form, nur um 90 Grad gedreht.
## Aufruf: godot --headless --path . --script res://tests/test_fenster_3d.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


## Grenzen aller Leisten in Weltkoordinaten relativ zum Ursprung der Wand: [min, max].
func _grenzen(leisten: Array) -> Array:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for l in leisten:
		var mi: MeshInstance3D = l
		var box: AABB = mi.get_aabb()
		lo = lo.min(mi.position + box.position)
		hi = hi.max(mi.position + box.position + box.size)
	return [lo, hi]


func _init() -> void:
	var welt = load("res://scripts/screens/execution_welt.gd").new()

	# Waagerechte Wand (Fenster entlang x): ein Feld breit
	var leisten: Array = welt._fenster_rahmen(Vector3.ZERO, true, Vector3(1.0, 0.1, 0.25))
	_check(leisten.size() == 4, "waagerecht: vier Leisten")
	var g: Array = _grenzen(leisten)
	var lo: Vector3 = g[0]
	var hi: Vector3 = g[1]
	_check(absf(lo.y - GameData.FENSTER_BRUSTHOEHE) < 0.001, "waagerecht: Fensterbank beginnt an der Brüstung")
	_check(absf(hi.y - GameData.FENSTER_STURZHOEHE) < 0.001, "waagerecht: Sturz endet an der Oberkante der Öffnung")
	_check(absf(lo.x + 0.5) < 0.001 and absf(hi.x - 0.5) < 0.001, "waagerecht: Leisten füllen das Feld entlang der Wand")

	# Senkrechte Wand (Fenster entlang z): dieselbe Höhe, Ausdehnung entlang z
	var senk: Array = welt._fenster_rahmen(Vector3.ZERO, false, Vector3(0.25, 0.1, 1.0))
	_check(senk.size() == 4, "senkrecht: vier Leisten")
	g = _grenzen(senk)
	lo = g[0]
	hi = g[1]
	_check(absf(lo.y - GameData.FENSTER_BRUSTHOEHE) < 0.001 and absf(hi.y - GameData.FENSTER_STURZHOEHE) < 0.001, "senkrecht: gleiche Höhe wie waagerecht")
	_check(absf(lo.z + 0.5) < 0.001 and absf(hi.z - 0.5) < 0.001, "senkrecht: Leisten füllen das Feld entlang der Wand")

	welt.free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
