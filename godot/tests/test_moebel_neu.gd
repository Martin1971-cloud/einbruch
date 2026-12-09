extends SceneTree
## Neue Möbel (Sessel, Stuhl, Tisch, Rundtisch, Pflanze): Bilder in allen vier Blickrichtungen,
## sie blockieren Laufwege und Sicht, und ein freier Umweg bleibt erhalten.
## Aufruf: godot --headless --path . --script res://tests/test_moebel_neu.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _teo() -> Array:
	for c in GameData.CREW:
		if c.id == "teo":
			var d: Dictionary = c.duplicate(true)
			d["gear"] = []
			return [d]
	return []


func _init() -> void:
	for code in GameData.MOEBEL_NEU_CODES:
		var typ: String = GameData.MOEBEL_TYP_FUER_CODE.get(code, "")
		_check(typ != "", "%s: hat einen Möbeltyp" % code)
		for richtung in ["sued", "west", "nord", "ost"]:
			var pfad: String = GameData.MOEBEL_BILD.get(typ, {}).get(richtung, "")
			_check(ResourceLoader.exists(pfad), "%s: Bild für %s vorhanden (%s)" % [code, richtung, pfad])

	var tid: String = GameData.TARGETS.keys()[0]
	var sim := Sim.create(GameData.TARGETS[tid], _teo(), {"teo": []}, GameData.car_now("limo", 85.0))
	var w: int = sim.fine_w
	var h: int = sim.fine_h
	# Startpunkte mitten im Raum, ein Feld vom Rand entfernt (der Körper braucht Platz)
	var links := Vector2i(Sim.SUB * 2 + Sim.SUB / 2, Sim.SUB * 2 + Sim.SUB / 2)
	var rechts := Vector2i(w - Sim.SUB * 2 - Sim.SUB / 2, Sim.SUB * 2 + Sim.SUB / 2)
	# Ein Feld breit, mit drei Feldern Lücke unten
	var x0 := Sim.SUB * 5
	var x1 := Sim.SUB * 6
	var luecke := Sim.SUB * 3
	for code in GameData.MOEBEL_NEU_CODES:
		# Eine Reihe aus dem Möbel mit einer Lücke unten: der Weg muss die Lücke nehmen.
		sim.fine_rows = Sim.paint_rows({"w": w, "h": h, "bg": "o", "paint": [[x0, 0, x1, h - luecke, code]]})
		_check(not sim.passable_f(Vector2i(x0, links.y)), "%s: blockiert den Laufweg" % code)
		_check(sim.blocks_sight_f(Vector2i(x0, links.y)), "%s: blockiert die Sicht" % code)
		var weg: Array = sim.bfs(links, rechts)
		_check(not weg.is_empty(), "%s: freier Umweg unten bleibt erhalten" % code)
		var durch_moebel := false
		for c in weg:
			if sim.ftile(c) == code:
				durch_moebel = true
		_check(not durch_moebel, "%s: der Weg führt nicht durch das Möbel" % code)
		# Quer durch die ganze Höhe: kein Weg mehr, und die Sicht ist gesperrt
		sim.fine_rows = Sim.paint_rows({"w": w, "h": h, "bg": "o", "paint": [[x0, 0, x1, h, code]]})
		_check(sim.bfs(links, rechts).is_empty(), "%s: ohne Lücke gibt es keinen Weg" % code)
		_check(sim.blockers_between(Vector2(links), Vector2(rechts)) >= 1.0, "%s: sperrt die Sicht über die Linie" % code)
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
