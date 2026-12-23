extends SceneTree
## Vitrinenmodelle (kurz und lang): jede GLB-Datei hat einen Glasdeckel und ihre Maße stimmen mit den Daten in GameData überein.
## Aufruf: godot --headless --path . --script res://tests/test_vitrine_modell.gd
var _fails := 0


func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1


## Transformation eines Knotens relativ zur Modellwurzel, ohne dass das Modell im Baum sein muss.
func _relativ(knoten: Node3D, wurzel: Node3D) -> Transform3D:
	var t := Transform3D()
	var k: Node = knoten
	while k != wurzel:
		t = (k as Node3D).transform * t
		k = k.get_parent()
	return t


func _init() -> void:
	for m in [GameData.VITRINE_MODELL, GameData.VITRINE_LANG_MODELL]:
		_pruefe_modell(m)
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)


func _pruefe_modell(m: Dictionary) -> void:
	var szene := load(m.pfad) as PackedScene
	_check(szene != null, "Modell lädt: %s" % m.pfad)
	if szene == null:
		return
	var modell := szene.instantiate() as Node3D
	root.add_child(modell)
	var deckel := modell.find_child("Glasdeckel", true, false)
	_check(deckel != null, "Modell hat einen Glasdeckel")
	var rahmen := AABB()
	var erster := true
	for mi in modell.find_children("*", "MeshInstance3D", true, false):
		var lokal: AABB = (mi as MeshInstance3D).get_aabb()
		var welt: AABB = _relativ(mi, modell) * lokal
		rahmen = welt if erster else rahmen.merge(welt)
		erster = false
	var groesse := rahmen.size
	_check(absf(groesse.x - float(m.breite)) < 0.02, "Breite %.3f passt zu %.3f" % [groesse.x, float(m.breite)])
	_check(absf(groesse.z - float(m.tiefe)) < 0.02, "Tiefe %.3f passt zu %.3f" % [groesse.z, float(m.tiefe)])
	_check(absf(groesse.y - float(m.hoehe)) < 0.02, "Höhe %.3f passt zu %.3f" % [groesse.y, float(m.hoehe)])
	_check(absf(rahmen.position.y) < 0.01, "Modell steht auf dem Boden (Unterkante %.3f)" % rahmen.position.y)
	modell.queue_free()
