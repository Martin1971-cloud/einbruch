extends SceneTree
## Vitrinendeckel: der Glasdeckel des Vitrinenmodells liegt oben auf dem Körper. Geprüft werden die Ziele mit Vitrinen.
## Aufruf: godot --headless --path . --script res://tests/test_deckel_3d.gd
const ZIELE := ["kuriositaet"]
var _fails := 0
var _index := 0
var _frames := 0
var _main: Node = null
var _ex: Node = null


func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1



## Liefert je Fehler eine Zeile. Jeder Deckel ist der Glasdeckel aus dem Vitrinenmodell und sitzt oben auf dem
## Körper (Höhe zwischen 70 % und 100 % der Modellhöhe, gemessen ab dem Vitrinenhalter). Ob er gerade sichtbar ist, regelt das Öffnen (siehe _sync).
## Der Halter, den die Vitrine im Szenenwurzelknoten ex trägt: Ursprung auf der Bodenoberkante ihres Feldes.
func _halter(knoten: Node, ex: Node) -> Node3D:
	var k := knoten
	while k.get_parent() != ex:
		k = k.get_parent()
	return k as Node3D


## Glas ist halbtransparent: die Fläche des Glasdeckels (oder eines Kindknotens) trägt ein Alpha-Material.
func _halbtransparent(knoten: Node) -> bool:
	for mi in [knoten] + knoten.find_children("*", "MeshInstance3D", true, false):
		if not (mi is MeshInstance3D):
			continue
		var mat := (mi as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
		if mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			return true
	return false


func _deckel_fehler(ex: Node) -> Array:
	var fehler := []
	var deckel: Dictionary = ex.get("_case_lids")
	var hoehe_modell: float = GameData.VITRINE_MODELL.hoehe
	for zelle in deckel:
		var lage := "Vitrine bei %s" % str(zelle)
		if (deckel[zelle] as Array).is_empty():
			fehler.append("%s: kein Deckel" % lage)
		if (deckel[zelle] as Array).size() > 1:
			fehler.append("%s: %d Deckel an einer Vitrine, erwartet 1" % [lage, (deckel[zelle] as Array).size()])
		for dk in deckel[zelle]:
			if dk is Sprite3D:
				continue  # Deckel einer langen Vitrine ist ein Bild über die ganze Länge, kein Modell
			if not (dk is Node3D) or (dk as Node3D).name != "Glasdeckel":
				fehler.append("%s: Deckel ist kein Glasdeckel aus dem Modell" % lage)
				continue
			var hoch: float = (dk as Node3D).global_position.y - _halter(dk, ex).global_position.y
			if hoch < hoehe_modell * 0.7 or hoch > hoehe_modell + 0.05:
				fehler.append("%s: Deckel liegt nicht oben auf dem Körper (Höhe %.2f)" % [lage, hoch])
			if not _halbtransparent(dk):
				fehler.append("%s: Glasdeckel ist nicht halbtransparent" % lage)
	return fehler


func _process(_d: float) -> bool:
	_frames += 1
	if _ex == null:
		if _frames % 4 != 1:
			return false
		if _index >= ZIELE.size():
			print("Ergebnis: %d Fehler" % _fails)
			quit(1 if _fails > 0 else 0)
			return true
		var G = root.get_node("/root/Game")
		G.reset()
		var z: String = ZIELE[_index]
		var cfg := {"target": GameData.TARGETS[z], "team": [], "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false}
		G.ausfuehrung_cfg = cfg
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("execution", {"config": cfg})
		_ex = _main.current
		_frames = 0
		return false
	if _frames < 4:
		return false
	var ziel: String = ZIELE[_index]
	var anzahl: int = (_ex.get("_case_lids") as Dictionary).size()
	print("== %s ==" % ziel)
	_check(anzahl > 0, "%s: Vitrinen gefunden (%d), Deckelprüfung ist nicht leer" % [ziel, anzahl])
	var fehler := _deckel_fehler(_ex)
	for f in fehler.slice(0, 3):
		print("  " + str(f))
	_check(fehler.is_empty(), "%s: Vitrinendeckel liegen auf ihrem Vitrinenbild (%d Fehler)" % [ziel, fehler.size()])
	_main.queue_free()
	_main = null
	_ex = null
	_index += 1
	_frames = 0
	return false
