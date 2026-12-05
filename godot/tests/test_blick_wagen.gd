extends SceneTree
## Prüft: Wer zum Fluchtwagen läuft, schaut am Ende zum Wagen (Einsteigen).
## Aufruf: godot --headless --path godot --script res://tests/test_blick_wagen.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var k: Dictionary = GameData.TARGETS.kiosk
	var teo: Dictionary = {}
	for c in GameData.CREW:
		if c.id == "teo":
			teo = c.duplicate(true)
			teo["gear"] = []
	var plans := {"teo": [
		{"t": "MOVE", "to": "aussen_eingang"},
		{"t": "CALL_CAR"},
		{"t": "MOVE", "to": "fluchtwagen", "board": true},
	]}
	var res := Sim.preview(k, [teo], plans, GameData.car_now("limo", 85.0))
	var end: Dictionary = res.crew_end.teo
	var zelle := Vector2i(int(end.cell[0]), int(end.cell[1]))
	var blick := Vector2i(int(end.face[0]), int(end.face[1]))
	var wagen := Vector2i(int(k.points.fluchtwagen[0]), int(k.points.fluchtwagen[1]))
	print("Blick zum Wagen:")
	_check(maxi(absi(zelle.x - wagen.x), absi(zelle.y - wagen.y)) <= 1, "Person endet am Wagen (%s, Wagen %s)" % [zelle, wagen])
	var vorher := absi(zelle.x - wagen.x) + absi(zelle.y - wagen.y)
	var nachher := absi(zelle.x + blick.x - wagen.x) + absi(zelle.y + blick.y - wagen.y)
	_check(nachher < vorher, "Blick zeigt zum Wagen (Blick %s)" % [blick])
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
