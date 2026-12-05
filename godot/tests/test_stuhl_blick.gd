extends SceneTree
## Stühle blicken zu dem Tisch, an dem sie stehen: in Blickrichtung liegt innerhalb von zwei Feldern ein
## Schreibtisch (Code P), ein Tresen (Code H), die Kasse auf dem Tresen (Code K) oder ein Tisch in der Dekoliste. Die Bildtabelle des Ziels muss
## für jede Blickrichtung ein Bild haben.
## Aufruf: godot --headless --path . --script res://tests/test_stuhl_blick.gd
const RICHTUNG := {"nord": Vector2i(0, -1), "sued": Vector2i(0, 1), "ost": Vector2i(1, 0), "west": Vector2i(-1, 0)}
const TISCHE := ["tisch", "rundtisch"]

var _fails := 0
var _geprueft := 0


func _check(cond: bool, label: String) -> void:
	if not cond:
		print("  FAIL " + label)
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _tisch_in_deko(liste: Array, feld: Vector2i) -> bool:
	for d in liste:
		if not String(d.kind) in TISCHE:
			continue
		var r: Array = d.rect
		if feld.x * Sim.SUB >= int(r[0]) and feld.x * Sim.SUB < int(r[2]) and feld.y * Sim.SUB >= int(r[1]) and feld.y * Sim.SUB < int(r[3]):
			return true
	return false


func _run() -> void:
	for id in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[id]
		if not t.has("fine"):
			continue
		var liste: Array = GameData.DEKO.get(id, [])
		var bilder: Dictionary = t.get("stuhl_bilder", GameData.STUHL_BILD)
		for d in liste:
			if d.kind != "stuhl":
				continue
			_geprueft += 1
			var r: Array = d.rect
			var feld := Vector2i(floori((float(r[0]) + float(r[2])) * 0.5 / Sim.SUB), floori((float(r[1]) + float(r[3])) * 0.5 / Sim.SUB))
			var blick := str(d.get("blick", "west"))
			var bezeichnung := "%s stuhl bei %s blickt %s" % [id, str(feld), blick]
			_check(RICHTUNG.has(blick), "%s: unbekannte Blickrichtung" % bezeichnung)
			_check(bilder.has(blick), "%s: kein Bild für diese Richtung" % bezeichnung)
			if not RICHTUNG.has(blick):
				continue
			var treffer := false
			for k in [1, 2]:
				var ziel: Vector2i = feld + RICHTUNG[blick] * k
				var code := Sim.plan_tile(t, ziel * Sim.SUB + Vector2i(Sim.SUB / 2, Sim.SUB / 2))
				if code == "P" or code == "H" or code == "K" or _tisch_in_deko(liste, ziel):
					treffer = true
					break
			_check(treffer, "%s: in Blickrichtung kein Tisch innerhalb von zwei Feldern" % bezeichnung)
	print("Geprüft: %d Stühle" % _geprueft)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
