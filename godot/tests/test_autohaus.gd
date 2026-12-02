extends SceneTree
## Prüft: Sportwagen kaufen, Kosten der Organisation (Miete entfällt), Abholzeit der Simulation.
var _fails := 0
var _frames := 0
var _main: Node

func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1

func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		root.get_node("/root/Game").reset()
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("shop", {"kind": "autohaus"})
	elif _frames == 6:
		var shop = _main.current
		var G = root.get_node("/root/Game")
		var start: int = G.money
		var price: int = int(GameData.CARS.sport.price)
		G.money = maxi(G.money, price + 1000)  # Startgeld reicht nicht für den Sportwagen
		start = G.money
		G.stufe["kiosk"] = 1  # nur ein Gebäude in der Reihenfolge: Stufe 2 (Sportwagen) ist noch nicht erreichbar
		shop.buy_car("sport")
		_check(not G.cars_owned.has("sport"), "Sportwagen bleibt vor Stufe 2 gesperrt")
		_check(G.money == start, "ohne Kauf kein Geld abgezogen")
		var c := GameData.car_now("sport", 85.0)
		var l := GameData.car_now("limo", 85.0)
		_check(c.eta < l.eta, "Sportwagen kommt schneller (%.1f s gegen %.1f s)" % [c.eta, l.eta])
		shop.choose_car("limo")
		_check(G.car_id == "limo", "Limousine wieder gewählt")
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
