extends SceneTree
## Beute in der Tasche: Verkauf beim Hehler zahlt den Satz des Hehlers, verkaufte Stücke verschwinden,
## die Tasche bleibt im Spielstand erhalten und alte Stände ohne Eintrag laden leer.
## Aufruf: godot --headless --path godot --script res://tests/test_beute_tasche.gd
var _fails := 0
var _frames := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames < 2:
		return false
	var G = root.get_node("/root/Game")
	G.reset()
	_check(G.beute.is_empty(), "Nach dem Start ist die Tasche leer")
	G.money = 0
	G.apply_result({"status": "ENTKOMMEN", "payout": 0, "heat": 0.0, "time": 0.0, "gefangen": [], "beute_mitgenommen": [{"id": "bild", "name": "Bild", "value": 500, "kat": "kunst"}]})
	_check(G.money == 0, "Ein Einbruch zahlt kein Geld mehr aus, die Beute kommt in die Tasche")
	_check(G.beute.size() == 1, "Die Beute aus dem Einbruch liegt in der Tasche")
	G.beute = []
	_check(G.erloes == 0, "Vor dem ersten Verkauf ist der Erlös null")
	G.beute = [{"id": "geld", "value": 1000, "kat": "bargeld"}, {"id": "bild", "value": 1000, "kat": "kunst"}]
	G.money = 0
	_check(G.verkaufe(0, "bar") == 900, "Bargeld-Hehler zahlt 90 % für Bargeld")
	_check(G.money == 900, "Der Erlös landet auf dem Konto")
	_check(G.beute.size() == 1, "Das verkaufte Stück ist aus der Tasche verschwunden")
	_check(G.verkaufe(0, "bar") == 400, "Bargeld-Hehler zahlt 40 % für Kunst")
	_check(G.beute.is_empty(), "Auch das zweite Stück ist verkauft")
	_check(G.erloes == 1300, "Der Erlös zählt nur verkaufte Beute (900 + 400)")
	_check(G.verkaufe(0, "bar") == 0, "Ein Verkauf ohne Stück bringt nichts")
	G.beute = [{"id": "bild", "value": 1000, "kat": "kunst"}]
	G._apply_save({"money": 5, "beute": G.beute})
	_check(G.beute.size() == 1 and str(G.beute[0].id) == "bild", "Die Tasche kommt aus dem Spielstand zurück")
	G._apply_save({"money": 5})
	_check(G.beute.is_empty(), "Alter Spielstand ohne Tasche lädt leer")
	G._apply_save({"money": 5, "erloes": 1300})
	_check(G.erloes == 1300, "Der Erlös kommt aus dem Spielstand zurück")
	G._apply_save({"money": 5})
	_check(G.erloes == 0, "Alter Spielstand ohne Erlös beginnt mit null")
	G.reset()
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
	return false
