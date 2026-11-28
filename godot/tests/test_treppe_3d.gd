extends SceneTree
## Prüft die Treppen für die 3D-Ansicht: Gebäude mit mehreren Etagen haben eine Treppe im unteren
## Geschoss (steigt zur nächsten Etage) und ein Podest im oberen Geschoss.
var _fails := 0

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

func _initialize() -> void:
	for t in GameData.TARGETS.values():
		var tid := str(t.get("id", ""))
		var etagen: Array = t.get("floors", [])
		if etagen.size() < 2:
			continue
		var unten := 0
		var oben := 0
		for k in range(etagen.size()):
			var fine: Dictionary = Sim.fine_spec(t)
			var n := 0
			for r in fine.paint:
				if String(r[4]) == "T" and int(r[1]) / Sim.SUB >= int(etagen[k].rows[0]) and int(r[1]) / Sim.SUB < int(etagen[k].rows[1]):
					n += 1
			if k == 0:
				unten = n
			else:
				oben = n
			print("  info %s Etage %d: %d Treppen" % [tid, k, n])
		_check(unten > 0, "%s: Treppe im unteren Geschoss" % tid)
		_check(oben > 0, "%s: Podest im oberen Geschoss" % tid)
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
