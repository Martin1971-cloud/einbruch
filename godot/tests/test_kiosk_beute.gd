extends SceneTree
## Kiosk "Zum Anker": Beutesumme und Auszahlung nach einem vollständigen Einbruch.
## Geprüft werden: genommene Beute gleich dem Beutewert der Ziel-Daten, jedes Stück
## ausgeliefert, Wertschrank-Teile ergeben seinen Wert, Dekoration bleibt liegen und die
## Auszahlung folgt der Hehler-Regel (Anteil je Kategorie).
## Aufruf: godot --headless --path . --script res://tests/test_kiosk_beute.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _team(ids: Array) -> Array:
	var out := []
	for c in GameData.CREW:
		if ids.has(c.id):
			var d: Dictionary = c.duplicate(true)
			d["gear"] = ["gloves"]
			out.append(d)
	return out


func _lauf(plan: Array) -> Sim:
	var sim := Sim.create(GameData.TARGETS["kiosk"], _team(["teo"]), {"teo": plan.duplicate(true)}, GameData.car_now("limo", 85.0))
	var n := 0
	while sim.status == "RUNNING" and n < 20000:
		sim.step(Sim.DT)
		n += 1
	return sim


func _init() -> void:
	var plan: Array = [
		{"t": "MOVE", "to": "aussen_eingang"},
		{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
		{"t": "OPEN", "on": "eingangstuer"},
		{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
		{"t": "TOOL", "tool": "lockpick", "on": "kasse"},
		{"t": "OPEN", "on": "kasse"},
		{"t": "TAKE", "loot": "kasse"},
		{"t": "MOVE", "cell": [8, 2]},
		{"t": "TOOL", "tool": "lockpick", "on": "safe"},
		{"t": "OPEN", "on": "safe"},
		{"t": "TAKE", "loot": "safe"},
		{"t": "CALL_CAR"},
		{"t": "MOVE", "to": "fluchtwagen", "board": true},
	]
	var kiosk: Dictionary = GameData.TARGETS["kiosk"]
	var sim := _lauf(plan)
	var genommen := ["kasse", "safe"]
	var soll := _beutewert_soll(kiosk, genommen)
	_pruefe_ausgang(sim)
	_pruefe_beute_summe(sim, genommen, soll)
	_pruefe_wertschrank(kiosk)
	_pruefe_dekoration(sim)
	_pruefe_tasche(sim, soll)
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)


func _pruefe_ausgang(sim: Sim) -> void:
	print("Ausgang:")
	_check(str(sim.status).begins_with("ENTKOMMEN"), "Der Einbruch gelingt (%s)" % sim.status)


## Beutewert aus den Ziel-Daten: alle Stücke, die der Plan nimmt.
func _beutewert_soll(kiosk: Dictionary, genommen: Array) -> int:
	var soll := 0
	for b in kiosk.loot:
		if genommen.has(str(b.id)):
			soll += int(b.value)
	return soll


func _pruefe_beute_summe(sim: Sim, genommen: Array, soll: int) -> void:
	print("Beutesumme:")
	var summe := 0
	for lid in genommen:
		var zustand: String = str(sim.loot[lid].state)
		_check(zustand == "DELIVERED", "%s ist ausgeliefert (Zustand %s)" % [lid, zustand])
		summe += int(sim.loot[lid].value)
	_check(summe == soll, "Beutewert gleich Ziel-Daten (%d € gegen %d €)" % [summe, soll])


## Wertschrank: die Teile ergeben zusammen den Wert des Stücks.
func _pruefe_wertschrank(kiosk: Dictionary) -> void:
	var safe_teile := 0
	for b in kiosk.loot:
		if str(b.id) == "safe":
			for teil in b.parts:
				safe_teile += int(teil[1])
			_check(safe_teile == int(b.value), "Wertschrank-Teile ergeben %d €" % safe_teile)


## Dekoration hat keinen Wert, bleibt liegen und fehlt in der Auflistung „zurückgelassen“.
func _pruefe_dekoration(sim: Sim) -> void:
	for lid in ["deko_regal", "deko_zeitung"]:
		var zustand: String = str(sim.loot[lid].state)
		_check(zustand != "CARRIED" and zustand != "DELIVERED", "%s bleibt liegen (Zustand %s)" % [lid, zustand])
	var zurueck: Array = sim.result().get("loot_missed", [])
	_check(zurueck.is_empty(), "Zurückgelassen ist leer, Dekoration fehlt in der Auflistung (%s)" % str(zurueck))


## Die Tasche hat Wert, liegt nicht über dem Beutewert, und die Schätzung folgt dem Allround-Satz.
func _pruefe_tasche(sim: Sim, soll: int) -> void:
	print("Beute in der Tasche:")
	var wert := 0
	for b in sim.beute_mitgenommen:
		wert += int(b.value)
	_check(wert > 0 and wert <= soll, "Die Tasche hat Wert und liegt nicht über dem Beutewert (%d €)" % wert)
	var erwartet := GameData.schaetzung([[6000, "bargeld"], [22000, "bargeld"]])
	_check(int(sim.result().schaetzung) == erwartet, "Die Schätzung folgt dem Allround-Satz (%d € gegen %d €)" % [int(sim.result().schaetzung), erwartet])
