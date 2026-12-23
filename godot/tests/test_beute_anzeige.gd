extends SceneTree
## Beute in der 3D-Ausführung: ein Gemälde mit Wandkennzeichen hängt als Bild an der Wand und hat keinen Würfel.
## Jede andere Beute zeigt ihr Icon statt eines gleich aussehenden gelben Würfels; Beute auf einer Platte steht in test_beute_platte.
## Aufruf: godot --headless --path . --script res://tests/test_beute_anzeige.gd
var _fails := 0


func _init() -> void:
	var ziel: Dictionary = GameData.TARGETS["kuriositaet"].duplicate(true)
	var auto: Dictionary = GameData.CARS["limo"].duplicate(true)
	auto["eta"] = float(auto.eta_base)
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	welt.cfg = {"target": ziel, "team": [], "car": auto}
	welt.sim = Sim.create(ziel, [], {}, auto)
	root.add_child(welt)
	welt._build_world()

	var wand := 0
	var icons := 0
	for l in ziel.loot:
		var lid: String = l.id
		if l.get("wall", false):
			wand += 1
			_pruefe("Gemälde %s hängt als Bild an der Wand" % lid, welt._paint_nodes.has(lid))
			_pruefe("Gemälde %s hat keinen Würfel" % lid, not welt._loot_nodes.has(lid))
			_pruefe("Gemälde %s liegt in keiner Vitrine" % lid, welt.sim.loot[lid].opened and not welt.sim.loot[lid].locked)
			var bild: Node3D = welt._paint_nodes.get(lid)
			var feld := Vector2i(int(l.pos[0]), int(l.pos[1]))
			var blick := GebaeudeBeute.wand_blick(ziel, feld)
			var wandpunkt := Vector2(feld.x + 1.0, feld.y + 0.5) if blick == "west" else Vector2(feld.x, feld.y + 0.5) if blick == "ost" else Vector2(feld.x + 0.5, feld.y + 1.0) if blick == "nord" else Vector2(feld.x + 0.5, feld.y)
			_pruefe("Gemälde %s hängt an der Wand, die der Editor meint (%s)" % [lid, blick], Vector2(bild.position.x, bild.position.z).distance_to(_flach(welt, wandpunkt)) <= 0.5)
		elif not l.get("leer", false) and not ziel.get("bild_unter", {}).has(lid):
			icons += 1
			var n = welt._loot_nodes.get(lid)
			_pruefe("Beute %s wird als Icon gezeigt" % lid, n is MeshInstance3D and (n as MeshInstance3D).mesh is QuadMesh)
	_pruefe("Das Testgebäude hat Gemälde an der Wand", wand > 0)
	var ecke: Vector2i = Sim._v2i(welt.sim.loot["portraet"].pos)
	_pruefe("Gemälde in der Ecke hängt an der sichtbaren hinteren Wand", GebaeudeBeute.wand_blick(ziel, ecke) == "sued")
	_pruefe("Das Testgebäude hat Beute als Icon", icons > 0)

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1


## Wandlinie in Weltkoordinaten: wie die Bilder steht sie auf dem Stockwerk, das _L verschiebt.
func _flach(welt: Node, punkt: Vector2) -> Vector2:
	var p: Vector3 = welt._L(Vector3(punkt.x, 0.0, punkt.y))
	return Vector2(p.x, p.z)
