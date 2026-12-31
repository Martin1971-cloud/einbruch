extends SceneTree
## Beute auf einer Möbelplatte: der Editor merkt sich die Platte (bild_unter), die 3D-Welt zeigt dort das Beute-Modell
## statt eines Icons, und das Modell verschwindet, sobald die Beute entwendet ist.
## Aufruf: godot --headless --path . --script res://tests/test_beute_platte.gd
var _fails := 0


func _init() -> void:
	var daten := {
		"map": ["WWWWWW", "W....W", "WPPPPW", "W....W", "WWWWWW"],
		"moebel": [{"code": "P", "pos": [2, 2], "breite": 3, "tiefe": 1}],
		"loot": [],
	}
	var platte := Vector2i(3, 2)
	var typ: String = GameData.MOEBEL_TYP_FUER_CODE["P"]
	_pruefe("Beute auf der Platte setzen", GebaeudeBeute.setze(daten, platte, "P", "kassette", 1000) == "")
	_pruefe("Der Editor merkt sich die Platte", daten.get("bild_unter", {}).get("kassette", "") == typ)
	_pruefe("Auf dem Boden braucht es keine Platte", GebaeudeBeute.setze(daten, Vector2i(1, 1), ".", "uhren", 800) == "" and not daten.get("bild_unter", {}).has("uhren"))

	var ziel: Dictionary = GameData.TARGETS["kuriositaet"].duplicate(true)
	var kachel := _platte_im_grundriss(ziel)
	ziel.loot = [{"id": "kassette", "name": GameData.ITEMS["kassette"].name, "kat": "bargeld", "pos": [kachel.x, kachel.y], "value": 1000, "weight": 5, "size": "mittel"}]
	ziel["bild_unter"] = {"kassette": "tisch"}
	var auto: Dictionary = GameData.CARS["limo"].duplicate(true)
	auto["eta"] = float(auto.eta_base)
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	welt.cfg = {"target": ziel, "team": [], "car": auto}
	welt.sim = Sim.create(ziel, [], {}, auto)
	root.add_child(welt)
	welt._build_world()

	_pruefe("Die Kassette liegt auf der Platte", welt._auf_platte.has("kassette"))
	_pruefe("Auf der Platte gibt es kein Icon mehr", not welt._loot_nodes.has("kassette"))
	var modell: Node3D = welt._auf_platte.get("kassette")
	var teile = modell.find_children("*", "MeshInstance3D", true, false) if modell else []
	_pruefe("Das Modell ist ein 3D-Objekt aus der Bibliothek", teile.size() > 0 and not (teile[0] as MeshInstance3D).mesh is QuadMesh)
	if modell:
		var hoehe: float = modell.position.y - welt._lift_for_floor(welt._etagen_versatz.get(modell, 0)).y  # über dem Boden der eigenen Etage
		_pruefe("Das Modell steht auf einer Platte in Tischhöhe und nicht auf dem Boden", hoehe > 0.3 and hoehe < 1.2)

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Lage der Beute, die im Gebäude schon auf einem Tisch liegt.
func _platte_im_grundriss(ziel: Dictionary) -> Vector2i:
	for l in ziel.loot:
		if ziel.bild_unter.get(l.id, "") == "tisch":
			return Vector2i(int(l.pos[0]), int(l.pos[1]))
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
