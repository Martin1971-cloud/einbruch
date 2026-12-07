extends SceneTree
## Optische Prüfung des Kiosks: eine Person steht im Gebäude, einmal bei geschlossener und einmal bei
## offener Tür. Geprüft wird die Sicht: bei geschlossener Tür verdeckt die Vorderwand die Figur, dann
## liegen Silhouette und Randumriss darüber. Bei offener Tür wird die Vorderwand auf 50 % durchlässig
## und beide Umrisse verschwinden. Die Bilder werden zusätzlich gespeichert, um sie anzusehen.
## Aufruf: xvfb-run godot --path . --script res://tests/test_kiosk_optik.gd
var _fails := 0
var _f := 0
var _main: Node
var _ex: Node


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


## Ist irgendein Knoten mit diesem Namen sichtbar? (Silhouette "Umriss", Randumriss "Rand")
func _sichtbar(n: Node, name: String) -> bool:
	if n.name == name and n is Sprite3D and n.visible:
		return true
	for c in n.get_children():
		if _sichtbar(c, name):
			return true
	return false


func _speichern(name: String) -> String:
	var bild := root.get_texture().get_image()
	# Im Headless-Modus wird nichts gerendert, dann gibt es kein Bild zum Speichern. Die Prüfungen laufen trotzdem.
	if bild == null:
		print("  (kein Bild im Headless-Modus, %s nicht gespeichert)" % name)
		return ""
	var pfad := ProjectSettings.globalize_path("user://" + name)
	bild.save_png(pfad)
	print("  Bild: " + pfad)
	return pfad


func _pruefe(offen: bool) -> void:
	var zustand := "offen" if offen else "zu"
	var ausblend := float(_ex.get("_ausblend"))
	if offen:
		_check(not _sichtbar(_main, "Umriss"), "Tür offen: keine Silhouette")
		_check(not _sichtbar(_main, "Rand"), "Tür offen: kein Randumriss")
		_check(absf(ausblend - GameData.VORDERWAND_DRINNEN) < 0.01, "Tür offen: Vorderwand auf %.0f %% (ist %.2f)" % [GameData.VORDERWAND_DRINNEN * 100.0, ausblend])
	else:
		_check(_sichtbar(_main, "Umriss"), "Tür zu: Silhouette über der Vorderwand")
		_check(_sichtbar(_main, "Rand"), "Tür zu: Randumriss sichtbar")
		_check(ausblend < 0.01, "Tür zu: Vorderwand bleibt fest (ist %.2f)" % ausblend)
	print("  (%s gespeichert)" % zustand)


func _process(_d: float) -> bool:
	_f += 1
	var G = root.get_node("/root/Game")
	if _f == 2:
		G.reset()
		var team: Array = []
		for c in GameData.CREW:
			if c.id == "teo":
				team.append(c.duplicate(true))
		var cfg := {"target": GameData.TARGETS.kiosk, "team": team, "plans": {"teo": [{"t": "MOVE", "cell": [8, 4]}]}, "car": GameData.car_now("limo", 85.0), "karte": false, "hehler": "allround"}
		G.ausfuehrung_cfg = cfg
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("execution", {"config": cfg})
		return false
	if _f == 3:
		_ex = _find(_main, "_refresh_ui")
		_ex.paused = true
		_ex.sim.crew[0].pos = Sim.center(Vector2i(8, 4))
		for _i in range(40):
			_ex._sync()
		return false
	if _f == 4:
		_ex._sync()
		return false
	if _f == 5:
		print("Tür geschlossen, Person im Raum:")
		_pruefe(false)
		_speichern("kiosk_tuer_zu.png")
		_ex.sim.open_cells[Vector2i(8, 6)] = true
		for _i in range(40):
			_ex._sync()
		return false
	if _f == 6:
		print("Tür offen, Person im Raum:")
		_pruefe(true)
		_speichern("kiosk_tuer_offen.png")
		print("Fehler: %d" % _fails)
		quit(1 if _fails > 0 else 0)
		return true
	return false
