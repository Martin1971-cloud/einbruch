extends SceneTree
## Geometrietest für das ganze Bild des Kiosks: Jedes Bild (Auto, Möbel, Pflanzen) wird auf den Bildschirm
## projiziert. Sein Verhältnis Höhe zu Breite im Bild muss dem Verhältnis der Bilddatei entsprechen, sonst
## wirkt es gestreckt oder gestaucht. Zusätzlich: Gebäude und Fluchtwagen liegen außerhalb voneinander,
## alle Bilder stehen auf dem Boden und unter der Wandhöhe, und keine zwei Bilder liegen übereinander.
## Aufruf: xvfb-run godot --path . --script res://tests/test_geometrie_bild.gd
const WAND_HOCH := 2.6
var _fails := 0
var _f := 0
var _main: Node
var _ex: Node
var _geprueft := 0
var _toleranz := 0.1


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


func _sprites(n: Node, liste: Array) -> Array:
	if n is Sprite3D:
		liste.append(n)
	for c in n.get_children():
		_sprites(c, liste)
	return liste


## Verhältnis Höhe zu Breite auf dem Bildschirm, aus den Eckpunkten des Bildes
func _bildschirm_verhaeltnis(sp: Sprite3D, cam: Camera3D) -> float:
	var breite: float = sp.texture.get_width() * sp.pixel_size
	var hoehe: float = sp.texture.get_height() * sp.pixel_size
	var mitte: Vector3 = sp.global_position
	# So wie das Bild tatsächlich gezeichnet wird: volle Ausrichtung zur Kamera oder aufrecht im Raum
	var rechts: Vector3 = cam.global_transform.basis.x.normalized()
	var oben: Vector3 = cam.global_transform.basis.y.normalized() if sp.billboard == BaseMaterial3D.BILLBOARD_ENABLED else Vector3.UP
	var unten_p := cam.unproject_position(mitte - oben * hoehe * 0.5)
	var oben_p := cam.unproject_position(mitte + oben * hoehe * 0.5)
	var links_p := cam.unproject_position(mitte - rechts * breite * 0.5)
	var rechts_p := cam.unproject_position(mitte + rechts * breite * 0.5)
	var bh := oben_p.distance_to(unten_p)
	var bb := links_p.distance_to(rechts_p)
	return bh / maxf(bb, 0.001)


func _pruefe() -> void:
	var cam: Camera3D = _ex._cam
	var wand_hoch: float = preload("res://scripts/screens/execution_grund.gd").WALL_H
	var liste := _sprites(_main, [])
	var ausmasse: Array = []
	for sp in liste:
		if sp.texture == null:
			continue
		_geprueft += 1
		if not sp.is_visible_in_tree():
			continue
		var soll: float = float(sp.texture.get_height()) / float(sp.texture.get_width())
		var ist := _bildschirm_verhaeltnis(sp, cam)
		var name: String = sp.texture.resource_path.get_file()
		_check(absf(ist - soll) / soll <= _toleranz, "%s: Proportion im Bild %.2f, Datei %.2f" % [name, ist, soll])
		var hoehe: float = sp.texture.get_height() * sp.pixel_size
		var unten: float = sp.position.y - hoehe * 0.5
		var oben: float = sp.position.y + hoehe * 0.5
		if name.begins_with("limo") or name.begins_with("kombi") or name.begins_with("sport") or name.begins_with("klein"):
			continue
		_check(unten >= -0.01 and oben <= wand_hoch + 0.01, "%s: steht auf dem Boden und unter der Wandhöhe (%.2f bis %.2f m)" % [name, unten, oben])
		ausmasse.append({"name": name, "x": sp.position.x, "z": sp.position.z, "w": sp.texture.get_width() * sp.pixel_size})
	_check(_geprueft > 0, "Bilder gefunden (%d), Prüfung ist nicht leer" % _geprueft)
	# Zwei Einrichtungsbilder dürfen sich am Boden nicht überlappen (Ausdehnung über die Bildbreite)
	var treffer := 0
	for i in range(ausmasse.size()):
		for j in range(i + 1, ausmasse.size()):
			var a: Dictionary = ausmasse[i]
			var b: Dictionary = ausmasse[j]
			var dx := absf(float(a.x) - float(b.x))
			var dz := absf(float(a.z) - float(b.z))
			if dx < (float(a.w) + float(b.w)) * 0.5 and dz < 0.3:
				treffer += 1
				print("    überlappt: %s und %s" % [a.name, b.name])
	_check(treffer == 0, "Einrichtungsbilder liegen nicht übereinander (%d Paare)" % treffer)
	# Fluchtwagen steht außerhalb des Gebäudes
	var umriss: Rect2 = _ex._building_box(_ex.cfg.target)
	var wagen: Vector3 = _ex._car_node.global_position
	var innen: bool = umriss.has_point(Vector2(wagen.x, wagen.z))
	_check(not innen, "Fluchtwagen steht außerhalb des Gebäudes")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _process(_d: float) -> bool:
	_f += 1
	var G = root.get_node("/root/Game")
	if _f == 2:
		G.reset()
		var cfg := {"target": GameData.TARGETS.kiosk, "team": [], "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false, "hehler": "allround"}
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
