extends SceneTree
## Treppe in der 3D-Ausführung: die Ausführung des Kuriositätenladens baut zwölf Stufen im EG-Treppenfeld,
## die bis zur Höhe einer Etage (LEVEL_H) steigen, und ein Podest im OG.
## Aufruf: godot --headless --path . --script res://tests/test_treppe_3d_bau.gd
var _main: Node
var _frames := 0
var _fails := 0

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

## Alle Kastenkörper unter dem Knoten, mit Position und Höhe.
func _kasten(knoten: Node, liste: Array) -> void:
	for ch in knoten.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is BoxMesh:
			liste.append(ch)
		_kasten(ch, liste)

func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var G = root.get_node("/root/Game")
		G.reset()
		G.unlocked["curiosity"] = true
		var cfg := {"target": GameData.TARGETS.curiosity, "team": [], "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false, "hehler": "allround"}
		G.ausfuehrung_cfg = cfg
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("execution", {"config": cfg})
		return false
	if _frames < 5:
		return false
	var ex: Node = _main.current
	var kasten: Array = []
	_kasten(ex, kasten)
	# Treppenfeld im EG: Mitte bei x = 4,5 und z = 8,5 (Feld 4,8), Stufen als Kasten 1 m breit
	var stufen: Array = []
	for k in kasten:
		var m := k as MeshInstance3D
		var bm := m.mesh as BoxMesh
		# Stufen haben die Holzfarbe; die Umrisse (dunkel, gleiche Form) zählen nicht
		var holz: bool = m.material_override is StandardMaterial3D and (m.material_override as StandardMaterial3D).albedo_color.is_equal_approx(Color(0.5, 0.36, 0.22))
		if holz and absf(m.position.x - 4.5) < 0.05 and absf(m.position.z - 8.5) < 0.6 and absf(bm.size.x - 1.0) < 0.05 and bm.size.y > 0.0:
			stufen.append(m)
	print("  info Stufen gefunden: %d" % stufen.size())
	_check(stufen.size() == 12, "Treppe hat zwölf Stufen")
	if stufen.size() == 12:
		var hoch := 0.0
		var steigend := true
		var letzte := -1.0
		for m in stufen:
			var bm := (m as MeshInstance3D).mesh as BoxMesh
			var oben := (m as MeshInstance3D).position.y + bm.size.y * 0.5
			steigend = steigend and oben > letzte
			letzte = oben
			hoch = maxf(hoch, oben)
		_check(steigend, "Stufen steigen von Stufe zu Stufe")
		_check(absf(hoch - ExecGrund.LEVEL_H) < 0.05, "oberste Stufe liegt auf Höhe der Etage")
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
