extends SceneTree
## Ablauf: Ergebnis eines gelungenen Einbruchs, dann "zurück zur Stadt". Die Stadt startet
## beim nächsten freien Gebäude. Bei einem Fehlschlag bleibt das gewählte Ziel.
## Aufruf: godot --headless --path . --script res://tests/test_zurueck_stadt.gd
var _frames := 0
var _main: Node
var _fails := 0
var _phase := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _finde(n: Node, m: String) -> Node:
	if n.has_method(m):
		return n
	for c in n.get_children():
		var r := _finde(c, m)
		if r != null:
			return r
	return null


func _ist_stadt() -> bool:
	return _main.current != null and str(_main.current.get_script().resource_path).ends_with("town.gd")


func _process(_delta: float) -> bool:
	_frames += 1
	var G = root.get_node("/root/Game")
	if _frames == 2:
		G.reset()
		G.target_id = "kiosk"
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		var erfolg := {"status": "ENTKOMMEN", "reason": "Test", "loot_taken": [], "loot_missed": [], "payout": 0, "heat": 0.0, "log": [], "crew": [], "events": []}
		G.apply_result(erfolg)
		_main.go("result", {"result": erfolg})
		return false
	if _frames == 6:
		var ergebnis := _finde(_main.current, "_zur_stadt")
		_check(ergebnis != null, "Ergebnisseite hat den Weg zurück in die Stadt")
		if ergebnis != null:
			ergebnis._zur_stadt({"status": "ENTKOMMEN"})
		return false
	if _frames == 9:
		_check(_ist_stadt(), "nach dem Erfolg ist die Stadt geöffnet")
		_check(G.target_id == "curiosity", "Stadt startet beim nächsten freien Gebäude (%s)" % G.target_id)
	if _frames == 10:
		G.target_id = "juwelier"
		var fehl_res := {"status": "GEFASST", "reason": "Test", "loot_taken": [], "loot_missed": [], "payout": 0, "heat": 0.0, "log": [], "crew": [], "events": []}
		_main.go("result", {"result": fehl_res})
		return false
	if _frames == 14:
		var fehl := _finde(_main.current, "_zur_stadt")
		if fehl != null:
			fehl._zur_stadt({"status": "GEFASST"})
		return false
	if _frames == 17:
		_check(G.target_id == "juwelier", "nach einem Fehlschlag bleibt das gewählte Ziel (%s)" % G.target_id)
		print("Fehler: %d" % _fails)
		quit(1 if _fails > 0 else 0)
		return true
	return false
