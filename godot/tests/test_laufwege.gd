extends SceneTree
## Laufwege und Sichtachse: jede Beute und jedes Dekoobjekt ist vom Eingang aus erreichbar
## (mit Körpergröße, also mit Laufbreite), und die Kasse ist von der Innentür aus zu sehen.
## Aufruf: godot --headless --path . --script res://tests/test_laufwege.gd
const ZIELE := ["kuriositaet"]
const SICHT_PROBEN := 24
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


## Sichtlinie: alle Stützpunkte zwischen Eingang und Ziel liegen auf begehbarem Grund (Wände und Objekte blockieren).
## Liefert "" bei freier Sicht, sonst die erste blockierte Stelle.
func _sicht_block(sim: Sim, von: Vector2i, bis: Vector2i) -> String:
	var a: Vector2 = Sim.center(von)
	var b: Vector2 = Sim.center(bis)
	for i in range(1, SICHT_PROBEN):
		var p: Vector2 = a.lerp(b, float(i) / SICHT_PROBEN)
		## Das letzte Feld vor dem Ziel gehört zum Körper des Ziels (Tisch, Kasse) und blockiert nicht.
		if p.distance_to(b) < Sim.SUB:
			break
		if not sim.body_clear(p):
			return "bei %s" % str(p)
	return ""


func _init() -> void:
	for tid in ZIELE:
		var t: Dictionary = GameData.TARGETS[tid]
		print("== %s ==" % tid)
		var sim := Sim.create(t, [], {}, GameData.car_now("limo", 85.0))
		for k in sim.doors.keys():
			sim.open_cells[k] = true
		var eingang := Sim._v2i(t.points.aussen_eingang)
		var innen := Vector2i(eingang.x, eingang.y - 1)
		for l in t.loot:
			var cell := Sim._v2i(l.pos)
			var erreichbar := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = cell + d
				if sim.body_clear(Sim.center(n)) and (not sim.path_to(Sim.center(innen), n).is_empty() or n == innen):
					erreichbar = true
			_check(erreichbar, "%s %s: vom Eingang aus erreichbar (Laufbreite)" % [tid, l.id])
		for e in GameData.DEKO.get(tid, []):
			if e.kind == "bild":
				continue
			var r: Array = e.rect
			var cell := Vector2i(floori((float(r[0]) + float(r[2])) * 0.5 / Sim.SUB), floori((float(r[1]) + float(r[3])) * 0.5 / Sim.SUB))
			var erreichbar := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = cell + d
				if sim.body_clear(Sim.center(n)) and (not sim.path_to(Sim.center(innen), n).is_empty() or n == innen):
					erreichbar = true
			_check(erreichbar, "%s deko %s %s: vom Eingang aus erreichbar (Laufbreite)" % [tid, e.kind, str(cell)])
		var kasse := Vector2i(-1, -1)
		for l in t.loot:
			if l.id == "kassette":
				kasse = Sim._v2i(l.pos)
		## Die Kasse liegt im anderen Raum. Gesehen wird sie durch die Innentür, nicht durch die Wand vom Eingang aus.
		var tuer := Vector2i(-1, -1)
		for k in sim.doors.keys():
			if k != eingang and str(sim.doors[k].get("kind", "")) == "tuer":
				tuer = k
		if kasse != Vector2i(-1, -1) and tuer != Vector2i(-1, -1):
			var blockiert := _sicht_block(sim, tuer, kasse)
			_check(blockiert == "", "%s kassette: von der Innentür aus zu sehen (Sichtachse%s)" % [tid, "" if blockiert == "" else ", blockiert " + blockiert])
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
