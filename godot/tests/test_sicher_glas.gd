extends SceneTree
## Einbruchssicheres Glas im Spiel: für Weg und Sicht eine Wand, ohne Aktion, mit Hinweis beim Darüberfahren.
## Die Zeichnung bleibt Glas. Aufruf: godot --headless --path . --script res://tests/test_sicher_glas.gd
var _fails := 0


func _init() -> void:
	var normal := _ziel()
	var sicher := _ziel()
	var fenster := _erstes_fenster(sicher)
	_pruefe("Kiosk hat ein Glasfenster zum Testen", fenster.x >= 0)
	for t in sicher.doors:
		if Sim._v2i(t.pos) == fenster:
			t["sicher"] = true

	var sim_normal := Sim.create(normal, [], {}, GameData.car_now("limo", 85.0))
	var sim := Sim.create(sicher, [], {}, GameData.car_now("limo", 85.0))
	var mitte := Vector2i(fenster.x * Sim.SUB + Sim.SUB / 2, fenster.y * Sim.SUB + Sim.SUB / 2)

	_pruefe("Einbrechbares Fenster bleibt Fenster in der Simulation", sim_normal.ftile(mitte) == "F")
	_pruefe("Einbruchssicheres Fenster wird in der Simulation zur Wand", sim.ftile(mitte) == "W")
	_pruefe("Einbruchssicheres Fenster blockiert die Sicht", sim.blocks_sight_f(mitte))
	_pruefe("Einbruchssicheres Fenster ist nicht begehbar", not sim.passable_f(mitte))
	_pruefe("Einbruchssicheres Fenster hat keine Aktion (kein Objektzustand)", not sim._obj_states().has("%d,%d" % [fenster.x, fenster.y]))
	_pruefe("Einbrechbares Fenster hat weiterhin einen Objektzustand", sim_normal._obj_states().has("%d,%d" % [fenster.x, fenster.y]))
	_pruefe("Hinweis beim Darüberfahren: einbruchssicheres Glas", Sim.sicheres_fenster_bei(sicher, fenster))
	_pruefe("Hinweis gilt nur für das Fenster selbst", not Sim.sicheres_fenster_bei(sicher, Vector2i(0, 0)))
	_pruefe("Einbrechbares Fenster ist kein einbruchssicheres", not Sim.sicheres_fenster_bei(normal, fenster))

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _ziel() -> Dictionary:
	return JSON.parse_string(JSON.stringify(GameData.TARGETS["kiosk"]))


func _erstes_fenster(ziel: Dictionary) -> Vector2i:
	for t in ziel.doors:
		if t.get("kind", "") == "glas":
			return Sim._v2i(t.pos)
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	if ok:
		print("  ok: ", name)
	else:
		print("  FEHLER: ", name)
		_fails += 1
