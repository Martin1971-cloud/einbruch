extends SceneTree
## Meilenstein "Einstieg ins Gebäude": erst wenn eine Person innerhalb des Gebäudes steht.
## Aufruf: godot --headless --path godot --script res://tests/test_einstieg.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var target: Dictionary = GameData.TARGETS["kiosk"]
	var teo: Dictionary = {}
	for c in GameData.CREW:
		if c.id == "teo":
			teo = c.duplicate(true)
			teo["gear"] = []
	var s := Sim.new()
	s._setup(target, [teo], {"teo": [{"t": "WAIT", "sec": 5.0}]}, {"eta": 0.0})
	var person = s.crew[0]
	var aussen := Sim.center_i(s.escape_cell)
	var innen := Sim.center_i(Vector2i(8, 2))
	_check(not s._aussen_feld.has(innen), "Wertschrankfeld liegt innerhalb des Gebäudes")
	person.pos = Vector2(aussen)
	s.step(0.1)
	_check(s.einstieg_time < 0.0, "Person draußen: noch kein Einstieg")
	person.pos = Vector2(innen)
	s.step(0.1)
	_check(s.einstieg_time >= 0.0, "Person drinnen: Einstieg ist erreicht")
	_check(s.result().get("einstieg_time", -1.0) >= 0.0, "Ergebnis enthält den Einstiegszeitpunkt")
	_check(s._meilenstein_erreicht("einstieg"), "Warten bis Einstieg ist erreicht, sobald jemand drinnen steht")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
