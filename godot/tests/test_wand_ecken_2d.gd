extends SceneTree
## Wandecken im Grundriss: Jedes Wandfeld, das einen Wandnachbarn hat, zeichnet seinen Balken bis zur gemeinsamen
## Feldkante. So stoßen Wände an Ecken und Knicken ohne Lücke zusammen. Geprüft werden die Balken, wie sie gezeichnet
## werden (nach der Begrenzung auf die Außenkanten).
## Aufruf: godot --headless --path . --script res://tests/test_wand_ecken_2d.gd
var _fails := 0
var _geprueft := 0
const TOL := 0.5


func _check(cond: bool, label: String) -> void:
	if not cond:
		print("  FAIL " + label)
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var g := GridView.new()
	g._cw = 26.0
	g._ch = 26.0
	for id in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[id]
		if not t.has("fine"):
			continue
		g.target = t
		var spec := Sim.fine_spec(t)
		var balken: Array = g._wand_zeichenbalken(spec)
		for r in spec.paint:
			if String(r[4]) != "W":
				continue
			for fy in range(int(r[1]), int(r[3]), Sim.SUB):
				for fx in range(int(r[0]), int(r[2]), Sim.SUB):
					_pruefe_feld(g, t, balken, id, fx, fy)
	g.free()
	print("Geprüft: %d Wandnachbarn" % _geprueft)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_feld(g: GridView, t: Dictionary, balken: Array, id: String, fx: int, fy: int) -> void:
	var rect: Rect2 = g._frect(float(fx), float(fy), float(fx + Sim.SUB), float(fy + Sim.SUB))
	var bezeichnung := "%s W bei %s" % [id, str([fx, fy])]
	var mitte := Vector2i(fx + Sim.SUB / 2, fy + Sim.SUB / 2)
	var richtungen := {
		"links": Vector2i(-Sim.SUB, 0), "rechts": Vector2i(Sim.SUB, 0),
		"oben": Vector2i(0, -Sim.SUB), "unten": Vector2i(0, Sim.SUB)}
	for name in richtungen:
		var f: Vector2i = mitte + richtungen[name]
		if f.x < 0 or f.y < 0 or f.x >= int(t.fine.w) or f.y >= int(t.fine.h) or Sim.plan_tile(t, f) != "W":
			continue
		_geprueft += 1
		var reicht := false
		for b in balken:
			var waagerecht: bool = b.size.x > b.size.y
			match name:
				"links":
					reicht = reicht or (waagerecht and b.position.x <= rect.position.x + TOL)
				"rechts":
					reicht = reicht or (waagerecht and b.end.x >= rect.end.x - TOL)
				"oben":
					reicht = reicht or (not waagerecht and b.position.y <= rect.position.y + TOL)
				"unten":
					reicht = reicht or (not waagerecht and b.end.y >= rect.end.y - TOL)
		_check(reicht, "%s: Nachbar %s ist Wand, aber der Balken endet vor der Feldkante" % [bezeichnung, name])
