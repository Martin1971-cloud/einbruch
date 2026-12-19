extends SceneTree
## Geometrieprüfung der 2D-Ansicht: Was der Spieler im Grundriss sieht, nicht nur die Daten.
## Jede Tür und jedes Fenster (Codes D und F) wird so gezeichnet, wie die Ansicht es tut:
## - genau so dick wie die Mauerlinie, also liegt sie in der Wand und ragt nicht über sie hinaus,
## - auf der Mittelachse der Mauer,
## - innerhalb der Außenkanten der Mauer in ihrer Richtung.
## Ein Fenster, das die volle Feldfläche füllt, schlägt hier fehl.
## Aufruf: godot --headless --path . --script res://tests/test_geometrie_2d.gd
var _fails := 0
var _geprueft := 0
const TOL := 0.5


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var g := GridView.new()
	g._cw = 26.0
	g._ch = 26.0
	var dicke := 0.25 * sqrt(g._cw * g._ch)
	for id in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[id]
		if not t.has("fine"):
			continue
		g.target = t
		var spec := Sim.fine_spec(t)
		var lines: Array = g._wand_linien(spec)
		for r in spec.paint:
			if String(r[4]) != "D" and String(r[4]) != "F":
				continue
			var rect: Rect2 = g._frect(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
			var streifen: Rect2 = g.oeffnungs_streifen(rect, lines)
			var bezeichnung := "%s %s bei %s" % [id, String(r[4]), str(r.slice(0, 4))]
			_geprueft += 1
			var quer := minf(streifen.size.x, streifen.size.y)
			_check(absf(quer - dicke) < 0.01, "%s: so dick wie die Mauer (%.2f gegen %.2f)" % [bezeichnung, quer, dicke])
			var senkrecht := streifen.size.y > streifen.size.x
			var mauer := _mauer_auf_achse(lines, streifen, senkrecht)
			_check(mauer.size != Vector2.ZERO, "%s: liegt auf der Mittelachse einer Mauer" % bezeichnung)
			if mauer.size != Vector2.ZERO:
				var s0 := streifen.position.y if senkrecht else streifen.position.x
				var s1 := streifen.end.y if senkrecht else streifen.end.x
				_check(s0 >= mauer.position.x - TOL and s1 <= mauer.end.x + TOL, "%s: bleibt innerhalb der Mauerenden" % bezeichnung)
	g.free()
	print("Geprüft: %d Öffnungen" % _geprueft)
	_check(_geprueft > 0, "Öffnungen gefunden (%d), Prüfung ist nicht leer" % _geprueft)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Alle Mauerstücke auf der Mittelachse des Streifens, zusammengefasst zu einem Bereich (x = Anfang, end.x = Ende,
## in der Richtung des Streifens). Leer, wenn keine Mauer auf der Achse liegt.
func _mauer_auf_achse(lines: Array, streifen: Rect2, senkrecht: bool) -> Rect2:
	var c := streifen.get_center()
	var lo := INF
	var hi := -INF
	for wl in lines:
		var wl_senk: bool = wl.size.y > wl.size.x
		if wl_senk != senkrecht:
			continue
		var quer_wand: float = wl.get_center().x if senkrecht else wl.get_center().y
		var quer_strich: float = c.x if senkrecht else c.y
		if absf(quer_wand - quer_strich) < TOL:
			lo = minf(lo, wl.position.y if senkrecht else wl.position.x)
			hi = maxf(hi, wl.end.y if senkrecht else wl.end.x)
	if lo == INF:
		return Rect2()
	return Rect2(lo, 0, hi - lo, 0)
