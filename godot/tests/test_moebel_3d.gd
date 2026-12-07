extends SceneTree
## Möbel im 3D-Grundriss: Regal, Schreibtisch und Zeitungsständer (Codes R, P, Z) stehen so, wie der Grundriss es verlangt.
## Steht ein Möbel an einer Wand, zeigt seine Raumseite in den Raum (Gegenseite der Wand). Ohne Wand zeigt es nach Süden.
## Aufruf: godot --headless --path . --script res://tests/test_moebel_3d.gd
const MOEBEL := ["R", "P", "Z", "G"]
## Regale und Schränke stehen immer an einer Wand (docs/RAUMREGELN.md, Abschnitt 2)
const WANDMOEBEL := ["R", "G"]

var _fails := 0
var _geprueft := 0


func _check(cond: bool, label: String) -> void:
	if not cond:
		print("  FAIL " + label)
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for id in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[id]
		if not t.has("fine"):
			continue
		var spec := Sim.fine_spec(t)
		for r in spec.paint:
			if not String(r[4]) in MOEBEL:
				continue
			_geprueft += 1
			var bezeichnung := "%s %s bei %s" % [id, r[4], str(r.slice(0, 4))]
			var seiten := ExecWelt.moebel_wand_seiten(t, r)
			var front := ExecWelt.moebel_front(t, r)
			if seiten.is_empty():
				_check(not String(r[4]) in WANDMOEBEL, "%s: Regal oder Schrank steht an einer Wand" % bezeichnung)
				_check(front == Vector2i(0, 1), "%s: ohne Wand zeigt es nach Süden" % bezeichnung)
				continue
			# An mehreren Wänden zählt die Wand an der langen Seite (siehe moebel_front)
			var lang_x: bool = int(r[2]) - int(r[0]) >= int(r[3]) - int(r[1])
			var erwartet: Vector2i = Vector2i(0, 1) if int(r[2]) - int(r[0]) > int(r[3]) - int(r[1]) else -seiten[0]
			for d in seiten:
				if (d.y != 0) == lang_x:
					erwartet = -d
					break
			_check(front == erwartet, "%s: Raumseite liegt der Wand an der langen Seite gegenüber" % bezeichnung)
			_check(not front in seiten, "%s: Raumseite ist nicht die Wandseite" % bezeichnung)
			var mx := int((int(r[0]) + int(r[2])) * 0.5)
			var my := int((int(r[1]) + int(r[3])) * 0.5)
			var raum := Vector2i(mx, my)
			var sb := Sim.SUB
			var nach := Vector2i(int(r[0]) - sb / 2, my) if front.x < 0 else Vector2i(int(r[2]) + sb / 2, my)
			if front.y != 0:
				nach = Vector2i(mx, int(r[1]) - sb / 2) if front.y < 0 else Vector2i(mx, int(r[3]) + sb / 2)
			_check(Sim.plan_tile(t, nach) != "W", "%s: vor dem Möbel ist Raum, keine Wand" % bezeichnung)
			_check(raum != nach, "%s: Raumseite zeigt weg vom Möbel" % bezeichnung)
	for id in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[id]
		for beute in t.get("bild_unter", {}):
			var gefunden := false
			for l in t.loot:
				gefunden = gefunden or l.id == beute
			_check(gefunden, "%s: Bild unter %s, aber die Beute fehlt" % [id, beute])
			_check(GameData.MOEBEL_BILD.has(t.bild_unter[beute]), "%s: Möbeltyp unter %s fehlt" % [id, beute])
			_geprueft += 1
	print("Geprüft: %d Möbel" % _geprueft)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
