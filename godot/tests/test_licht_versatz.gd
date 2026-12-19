extends SceneTree
## Lichter und Versatz der Darstellung: Lampen stehen auf begehbaren Feldern im Gebäude, und der Versatz
## eines Bildes bleibt bei höchstens einem Achtel Feld. Die Logik ist davon nicht betroffen.
## Aufruf: godot --headless --path . --script res://tests/test_licht_versatz.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	for tid in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[tid]
		var lichter: Array = t.get("lichter", [])
		if lichter.is_empty() and not GameData.DEKO.has(tid):
			continue
		print("== %s ==" % tid)
		for l in lichter:
			var x := int(l.feld[0])
			var y := int(l.feld[1])
			var code := String(t.map[y][x])
			_check(code != "W" and code != "o", "%s Lampe %s: auf einem Raumfeld (Code %s)" % [tid, str(l.feld), code])
			_check(float(l.hoehe) < 2.6, "%s Lampe %s: unter der Wandhöhe 2.6 m" % [tid, str(l.feld)])
		for e in GameData.DEKO.get(tid, []):
			var r: Array = e.rect
			var v := ExecWelt.versatz(r)
			var innen := absf(v.x) <= 0.125 and absf(v.y) <= 0.125
			_check(innen, "%s deko %s %s: Versatz %s höchstens ein Achtel Feld" % [tid, e.kind, str(r), str(v)])
			_check(v == ExecWelt.versatz(r), "%s deko %s %s: Versatz ist fest, nicht zufällig" % [tid, e.kind, str(r)])
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
