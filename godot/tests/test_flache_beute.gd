extends SceneTree
## Beute auf einer Möbelplatte (Zieldaten "bild_unter"): das Blatt liegt auf der Plattenhöhe, hat zwei Rollen an den
## Schmalseiten, liegt vor dem Tischbild und ist unter der Beute-Id registriert, damit die Anzeige es beim Entwenden ausblendet.
## Aufruf: godot --headless --path . --script res://tests/test_flache_beute.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var t: Dictionary = GameData.TARGETS["kuriositaet"]
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	welt.cfg = {"target": t}

	_check(t.bild_unter.has("pergamente"), "Kurio: Pergamente liegen auf einer Platte")
	var lid := "pergamente"
	welt._beute_auf_platte(lid, Vector3(13.5, 0, 16.5), 1.27)
	_check(welt._auf_platte.has(lid), "Blatt ist unter der Beute-Id registriert")
	var blatt: MeshInstance3D = welt._auf_platte[lid]
	# Die Anhebung der Etage übernimmt die Zuordnung der festen Teile, das Blatt bleibt auf Plattenhöhe
	_check(absf(blatt.position.y - (welt.BODEN_OBEN + 1.27 * GameData.MOEBEL_PLATTE_ANTEIL + 0.005)) < 0.001, "Blatt liegt auf der Platte des Bildes")
	_check(blatt.position.z > 16.5, "Blatt liegt vor dem Tischbild zur Kamera hin")
	var rollen := 0
	for ch in blatt.get_children():
		if ch is MeshInstance3D and ch.mesh is CylinderMesh:
			rollen += 1
	_check(rollen == 2, "zwei Rollen an den Schmalseiten")

	welt.free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
