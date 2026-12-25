extends SceneTree
## Wände, die dünner als ein Feld sind, werden als durchgehende Linien mit geschlossenen Ecken gezeichnet.
## Aufruf: godot --headless --path godot --script res://tests/test_wand_duenn.gd
var _fails := 0
var _lief := false


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_delta: float) -> bool:
	if _lief:
		return true
	_lief = true
	var g := GridView.new()
	g.target = GameData.TARGETS["testhaus"]
	g.size = Vector2(1000, 700)
	g._layout()
	var spec: Dictionary = Sim.fine_spec(g.target)
	var balken := g._wand_zeichenbalken(spec)
	var waende: int = spec.paint.filter(func(r): return String(r[4]) == "W").size()
	_check(balken.size() <= waende, "Keine Stücke je Feld: %d Balken für %d Wände" % [balken.size(), waende])
	var links := INF
	var rechts := -INF
	for b in balken:
		if b.size.y > b.size.x:
			links = minf(links, b.position.x)
			rechts = maxf(rechts, b.end.x)
	var buendig := balken.all(func(b): return b.position.x >= links - 0.01 and b.end.x <= rechts + 0.01)
	_check(buendig, "Keine Wandlinie steht seitlich über die Außenwände hinaus")
	g.free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
