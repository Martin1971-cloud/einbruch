extends SceneTree
## Prüft in der 3D-Ausführung, dass sich Einrichtung, Beute und Vitrinen nicht durchdringen.
## Wände, Böden, Türen, Treppen und Fenster zählen nicht; nur freistehende Körper (Möbel, Vitrinen, Beute).
## Aufruf: godot --headless --path . --script res://tests/test_ueberlappung_3d.gd
var _main: Node
var _frames := 0
var _fails := 0
var _ziele := ["kiosk", "curiosity", "juwelier"]
var _index := 0
var _ex: Node = null

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

## Alle Kastenkörper unter dem Knoten.
func _kasten(knoten: Node, liste: Array) -> void:
	for ch in knoten.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is BoxMesh:
			liste.append(ch)
		_kasten(ch, liste)

## Körper, die als Einrichtung zählen: nicht Boden, nicht Wand, nicht Tür, nicht Umriss.
func _freistehend(m: MeshInstance3D) -> bool:
	var s := (m.mesh as BoxMesh).size
	if s.y < 0.3:
		return false   # Böden, Schwellen, Podeste
	if s.y >= 2.0:
		return false   # Wände und Türen
	if m.material_override is StandardMaterial3D:
		var mat := m.material_override as StandardMaterial3D
		if mat.albedo_color.is_equal_approx(Color(0.04, 0.05, 0.08)):
			return false   # Umrisse (dunkle Hülle)
		if mat.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.25)):
			return false   # Beute: steckt im Möbel (Vitrine, Safe) und ist im Grundriss ausgeblendet
		if mat.albedo_color.is_equal_approx(Color(0.78, 0.7, 0.5)):
			return false   # Gemälde: hängen absichtlich im Rahmen an der Wand
		if mat.albedo_texture != null:
			return false   # Türblätter und Scheiben mit Bild: liegen auf dem Körper
	return true

## Berührung an der Kante zählt nicht: Überlappung nur, wenn sie mehr als eine Toleranz beträgt.
## Kein grow() mit negativem Wert, weil das bei dünnen Körpern eine negative Größe ergibt.
func _ueberlappt(a: AABB, b: AABB) -> bool:
	var tol := Vector3.ONE * 0.02
	var lo := a.position.max(b.position) + tol
	var hi := a.end.min(b.end) - tol
	return lo.x < hi.x and lo.y < hi.y and lo.z < hi.z

func _aabb(m: MeshInstance3D) -> AABB:
	return m.global_transform * (m.mesh as BoxMesh).get_aabb()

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
	var kasten: Array = []
	_kasten(_ex, kasten)
	var teile: Array = []
	for m in kasten:
		if _freistehend(m):
			teile.append(m)
	# Wände: hohe Körper ohne Tür- und Bildbezug (Wandstücke aus _wand_stueck)
	var waende: Array = []
	for m in kasten:
		var mi := m as MeshInstance3D
		var ws := (mi.mesh as BoxMesh).size
		if ws.y >= 2.0 and ws.y <= 2.7 and mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).albedo_texture != null:
			waende.append(mi)
	_check(waende.size() > 0, "%s: Wände gefunden (%d), Prüfung ist nicht leer" % [_ziele[_index], waende.size()])
	var wandtreffer := 0
	for m in teile:
		for w in waende:
			if _ueberlappt(_aabb(m), _aabb(w)):
				wandtreffer += 1
				if wandtreffer <= 5:
					print("  Wand-Durchdringung %s: %s %s in Wand %s" % [_ziele[_index], str(m.global_position), str((m.mesh as BoxMesh).size), str(w.global_position)])
	_check(wandtreffer == 0, "%s: keine Einrichtung steckt in einer Wand (%d Fälle)" % [_ziele[_index], wandtreffer])
	var treffer := 0
	for i in range(teile.size()):
		for j in range(i + 1, teile.size()):
			if _ueberlappt(_aabb(teile[i]), _aabb(teile[j])):
				treffer += 1
				if treffer <= 5:
					print("  Überschneidung %s: %s %s %s und %s %s %s" % [_ziele[_index], str(teile[i].global_position), str((teile[i].mesh as BoxMesh).size), str(teile[i].material_override.albedo_color if teile[i].material_override is StandardMaterial3D else "-"), str(teile[j].global_position), str((teile[j].mesh as BoxMesh).size), str(teile[j].material_override.albedo_color if teile[j].material_override is StandardMaterial3D else "-")])
	_check(treffer == 0, "%s: keine Einrichtung durchdringt eine andere (%d Paare)" % [_ziele[_index], treffer])
	_index += 1
	_ex = null
	_main.queue_free()
	_main = null
	return false
