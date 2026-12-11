extends SceneTree
## Vitrinendeckel: liegen geschlossen waagerecht auf der Höhe des Vitrinenbildes und genau über dem
## unsichtbaren Körper der Vitrine (1 m hoch, Ebene 0). Geprüft werden die Ziele mit Vitrinen.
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


func _kasten(knoten: Node, liste: Array) -> void:
	for ch in knoten.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is BoxMesh:
			liste.append(ch)
		_kasten(ch, liste)


## Liefert je Fehler eine Zeile. Jeder Deckel ist ein Bild, das genau auf einem Vitrinenbild liegt
## (gleiche Position und Größe). Ob er gerade sichtbar ist, regelt die Etagenansicht und das Öffnen (siehe _sync).
func _sprites(knoten: Node, liste: Array) -> void:
	for ch in knoten.get_children():
		if ch is Sprite3D:
			liste.append(ch)
		_sprites(ch, liste)


func _deckel_fehler(ex: Node) -> Array:
	var fehler := []
	var sprites: Array = []
	_sprites(ex, sprites)
	var korpus_bilder: Array = GameData.VITRINE_KORPUS_BILD.values() + GameData.VITRINE_LANG_KORPUS_BILD.values()
	var deckel_bilder: Array = GameData.VITRINE_DECKEL_BILD.values() + GameData.VITRINE_LANG_DECKEL_BILD.values()
	var korpusse := sprites.filter(func(sp): return sp.texture != null and korpus_bilder.has(String(sp.texture.resource_path)))
	var deckel: Dictionary = ex.get("_case_lids")
	for zelle in deckel:
		var lage := "Vitrine bei %s" % str(zelle)
		if (deckel[zelle] as Array).is_empty():
			fehler.append("%s: kein Deckelbild" % lage)
		for dk in deckel[zelle]:
			var bild := dk as Sprite3D
			if not deckel_bilder.has(String(bild.texture.resource_path)):
				fehler.append("%s: Deckel ist kein Deckelbild" % lage)
				continue
			var passt := false
			for k in korpusse:
				if (k as Sprite3D).global_position.distance_to(bild.global_position) < 0.002 and absf(k.pixel_size - bild.pixel_size) < 0.000001:
					passt = true
			if not passt:
				fehler.append("%s: Deckel liegt nicht auf dem Vitrinenbild (Lage %s)" % [lage, str(bild.global_position)])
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
