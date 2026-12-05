extends SceneTree
## Abstand der Dekoobjekte: Anlaufseite frei, nicht eingeschlossen, kein anderes Objekt direkt daneben.
## Aufruf: godot --headless --path . --script res://tests/test_deko_abstand.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	for tid in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[tid]
		var hat_deko := false
		for l in t.loot:
			if l.get("leer", false):
				hat_deko = true
		if not hat_deko:
			continue
		print("== %s ==" % tid)
		var sim := Sim.create(t, [], {}, GameData.car_now("limo", 85.0))
		for k in sim.doors.keys():
			sim.open_cells[k] = true
		# Felder mit anderen Objekten (Beute, Türen) und mit Wand/Tresen/Tresor (nicht begehbar)
		var objekt_felder := {}
		for l in t.loot:
			objekt_felder[Sim._v2i(l.pos)] = true
		for k in sim.doors.keys():
			objekt_felder[k] = true
		if sim.panel.has("pos"):
			objekt_felder[sim.panel.pos] = true
		for l in t.loot:
			if not l.get("leer", false):
				continue
			var cell := Sim._v2i(l.pos)
			var nachbarn: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			var frei := 0
			var anlauf := false
			for d in nachbarn:
				var n: Vector2i = cell + d
				var ok := sim.body_clear(Sim.center(n))
				if ok:
					frei += 1
					if not sim.path_to(Sim.center(Sim._v2i(t.points.aussen_eingang)), n).is_empty() or n == Sim._v2i(t.points.aussen_eingang):
						anlauf = true
			_check(anlauf, "%s %s: Anlaufseite frei und erreichbar" % [tid, l.id])
			_check(frei >= 2, "%s %s: nicht eingeschlossen (mind. 2 freie Nachbarfelder, hat %d)" % [tid, l.id, frei])
			# Abstand: kein anderes Objekt (Beute, Tür, Alarmpanel) auf einem der vier Nachbarfelder; diagonal ist erlaubt
			var nah := ""
			for d in nachbarn:
				var n: Vector2i = cell + d
				if objekt_felder.has(n):
					nah += " %s" % str(n)
			_check(nah == "", "%s %s: kein anderes Objekt direkt daneben%s" % [tid, l.id, nah])
		# Dekoration aus der DEKO-Liste (Pflanzen, Stühle, Regale) steht nicht in der Beute-Liste: gleiche Regeln.
		# Wandbilder hängen an der Wand und werden hier nicht geprüft.
		# Die Regel nennt Beute, Türen und Alarmpanel. Andere Dekoration direkt daneben ist erlaubt (Stuhl am Schreibtisch).
		var echte_felder := {}
		for l in t.loot:
			if not l.get("leer", false):
				echte_felder[Sim._v2i(l.pos)] = true
		for k in sim.doors.keys():
			echte_felder[k] = true
		if sim.panel.has("pos"):
			echte_felder[sim.panel.pos] = true
		for e in GameData.DEKO.get(tid, []):
			if e.kind == "bild":
				continue
			var r: Array = e.rect
			var cell := Vector2i(floori((float(r[0]) + float(r[2])) * 0.5 / Sim.SUB), floori((float(r[1]) + float(r[3])) * 0.5 / Sim.SUB))
			var frei := 0
			var nah := ""
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = cell + d
				if echte_felder.has(n):
					nah += " %s" % str(n)
				if sim.body_clear(Sim.center(n)):
					frei += 1
			_check(nah == "", "%s deko %s %s: kein Objekt direkt daneben%s" % [tid, e.kind, str(cell), nah])
			_check(frei >= 2, "%s deko %s %s: nicht eingeschlossen (hat %d)" % [tid, e.kind, str(cell), frei])
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
