extends SceneTree
## Maße und Ausrichtung der Einrichtung im Kiosk, geprüft im gebauten Raum:
## jedes Bild hat seine Höhe aus OBJEKT_HOEHE, steht auf dem Boden, bleibt unter der Wandhöhe und liegt
## nicht in einer Wand. Ein Stuhl zeigt zu der Theke oder dem Schreibtisch, an dem er steht.
## Aufruf: xvfb-run godot --path . --script res://tests/test_objekt_masse.gd
const WAND_HOCH := 2.6
var _fails := 0
var _f := 0
var _main: Node
var _ex: Node
var _geprueft := 0

const HOEHEN := {"kasse": "kasse"}
const WAND_CODES := ["W", "D", "F"]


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


func _art(pfad: String) -> String:
	if "moebel_neu/" in pfad:
		return pfad.get_file().get_slice("_", 0)
	if pfad.ends_with("kasse_aufsatz.png"):
		return "kasse"
	return ""


func _pruefe() -> void:
	var sim = _ex.sim
	var sb := Sim.SUB
	var wand_hoch: float = preload("res://scripts/screens/execution_grund.gd").WALL_H
	var liste := _sprites(_main, [])
	for sp in liste:
		var pfad: String = sp.texture.resource_path
		var art := _art(pfad)
		if art == "":
			continue
		_geprueft += 1
		var hoehe: float = sp.texture.get_height() * sp.pixel_size
		var oben: float = sp.position.y + hoehe * 0.5
		var unten: float = sp.position.y - hoehe * 0.5
		var sub := Vector2i(floori(sp.position.x * sb), floori(sp.position.z * sb))
		if "moebel_neu/" in pfad:
			# Möbelbilder der Blickrichtungen haben alle denselben Maßstab, nicht eine feste Höhe
			_check(absf(sp.pixel_size - 1.0 / GameData.MOEBEL_PX_PRO_M) < 1e-6, "%s: Maßstab wie die übrigen Möbel" % art)
		else:
			var ziel_hoehe: float = GameData.OBJEKT_HOEHE[HOEHEN[art]]
			_check(absf(hoehe - ziel_hoehe) < 0.02, "%s: Höhe %.2f m (Soll %.2f m)" % [art, hoehe, ziel_hoehe])
		_check(unten >= 0.05, "%s: steht auf dem Boden oder auf der Theke (Fuß %.2f m)" % [art, unten])
		_check(oben <= wand_hoch, "%s: unter der Wandhöhe (%.2f m von %.1f m)" % [art, oben, wand_hoch])
		_check(not (sim.ftile(sub) in WAND_CODES), "%s: liegt nicht in einer Wand" % art)
		if art == "stuhl" and not GameData.MOEBEL_NEU_CODES.has(sim.ftile(sub)):
			# Richtung kommt aus der Liste der Dekoration: der Stuhl steht am Eintrag mit gleicher Mitte
			# (Möbel aus dem Grundriss, Kachel U, haben keinen Dekoeintrag und zeigen nach ihrem Bild)
			var eintrag := {}
			for d in GameData.DEKO.get("kiosk", []):
				if d.kind != "stuhl":
					continue
				var r: Array = d.rect
				var mitte := Vector2((float(r[0]) + float(r[2])) * 0.5, (float(r[1]) + float(r[3])) * 0.5) / float(sb)
				if mitte.distance_to(Vector2(sp.position.x, sp.position.z)) < 0.3:
					eintrag = d
			_check(not eintrag.is_empty(), "stuhl: steht an einem Eintrag der Dekoration")
			if not eintrag.is_empty():
				var richtung := str(eintrag.get("blick", "west"))
				_check(pfad == GameData.MOEBEL_BILD["stuhl"][richtung], "stuhl: Bild zeigt nach %s wie in der Liste" % richtung)
	_check(_geprueft > 0, "Einrichtungsbilder gefunden (%d), Prüfung ist nicht leer" % _geprueft)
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
