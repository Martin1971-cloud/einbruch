extends SceneTree
## Einstieg ohne Alarm für jedes Gebäude mit Alarmanlage.
## Die vollständigen Durchläufe stehen in den Ziel-Tests (Kiosk: test_kiosk_durchlauf).
## Aufruf: godot --headless --path . --script res://tests/test_ziel_durchlauf.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _erreichbar(sim: Sim, starts: Array, tuer: Vector2i) -> bool:
	for start in starts:
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = tuer + dd
			if n == start or not sim.path_to(Sim.center(start), n).is_empty():
				return true
	return false


func _init() -> void:
	# Grundsatz: Jedes Gebäude mit Alarmanlage braucht einen Weg ohne Alarm von außen. Entweder eine
	# Schwachstelle (Tür oder Fenster ohne Alarmkontakt) oder die Eintrittskarte des Informanten für die Haupttür.
	print("== Einstieg ohne Alarm ==")
	for tid in GameData.ORDER:
		var t: Dictionary = GameData.TARGETS[tid]
		if not t.has("panel"):
			continue
		var sim := Sim.create(t, [], {}, GameData.car_now("limo", 85.0))
		for k in sim.doors.keys():
			sim.open_cells[k] = true
		var starts: Array = []
		for pid in ["aussen_eingang", "aussen_schaufenster"]:
			if t.points.has(pid):
				starts.append(Sim._v2i(t.points[pid]))
		var schwachstelle := false
		for d in t.get("doors", []):
			if t.get("gesichert", []).has(str(d.id)):
				continue
			if _erreichbar(sim, starts, Sim._v2i(d.pos)):
				schwachstelle = true
		var karte_weg := false
		var kt := str(t.get("karte_tuer", ""))
		if kt != "" and t.get("gesichert", []).has(kt):
			for d in t.get("doors", []):
				if str(d.id) == kt and _erreichbar(sim, starts, Sim._v2i(d.pos)):
					karte_weg = true
		_check(schwachstelle or karte_weg, "%s: Einstieg ohne Alarm über Schwachstelle oder Eintrittskarte" % tid)

	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
