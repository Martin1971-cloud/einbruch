extends SceneTree
## Ohne Umsehen zeigt das Planer-Menü das Gewicht der Beute nicht. Mit Umsehen zeigt es das Gewicht.
## Prüft die Beschriftung der Kasse im Menü auf dem Feld des Objekts.
## Aufruf: godot --headless --path godot --script res://tests/test_beute_verdeckt.gd
var _fails := 0
var _frames := 0
var _main: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _beschriftung(p, feld: Vector2i, lid: String) -> String:
	for x in p._object_entries(feld):
		if str(x[1].get("t", "")) == "TAKE" and str(x[1].get("loot", "")) == lid:
			return str(x[0])
	return ""


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		var G = root.get_node("/root/Game")
		G.reset()
		G.target_id = "kiosk"
		G.tools_owned["lockpick"] = true
		G.team = []
		for c in GameData.CREW:
			if c.id == "otto":
				var d: Dictionary = c.duplicate(true)
				d["gear"] = ["gloves"]
				G.team.append(d)
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		var p = _main.current
		p._active = "otto"
		var schritte := [
			{"t": "MOVE", "to": "aussen_eingang"},
			{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
			{"t": "OPEN", "on": "eingangstuer"},
			{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
			{"t": "TOOL", "tool": "lockpick", "on": "kasse"},
			{"t": "OPEN", "on": "kasse"},
		]
		for s in schritte:
			p._add("otto", s)
		p._on_changed()
		var kasse := Vector2i(-1, -1)
		for l in GameData.TARGETS["kiosk"].loot:
			if l.id == "kasse":
				kasse = Sim._v2i(l.pos)
		var G = root.get_node("/root/Game")
		var kg_text := "1 kg"

		G.setze_ermittlung("kiosk", 0)
		var ohne := _beschriftung(p, kasse, "kasse")
		_check(ohne != "", "Kasse ohne Umsehen: Beute nehmen wird angeboten")
		_check(not ohne.contains(kg_text), "Kasse ohne Umsehen: kein Gewicht im Text (%s)" % ohne)
		_check(p._traglast_luecke() == 0.0, "Ohne Umsehen: keine Traglast-Lücke verraten")

		G.setze_ermittlung("kiosk", 1)
		var mit := _beschriftung(p, kasse, "kasse")
		_check(mit.contains(kg_text), "Kasse mit Umsehen: Gewicht steht im Text (%s)" % mit)

		G.setze_ermittlung("kiosk", 0)
		G.gelernt["kiosk"] = true
		var gelernt_text := _beschriftung(p, kasse, "kasse")
		_check(gelernt_text.contains(kg_text), "Nach einem Durchlauf (gelernt): Gewicht steht im Text (%s)" % gelernt_text)
		G.gelernt.erase("kiosk")

		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
