extends SceneTree
## Stühle und Sessel blicken zu einem Objekt (Schreibtisch P, Theke H, Kasse K oder ein Tisch) oder in den Raum, nie
## auf eine nahe Wand: geprüft werden die zwei Felder in Blickrichtung. Das gilt für die Dekoliste und die Sitzmöbel
## im Grundriss. Die Bildtabelle muss für jede Blickrichtung ein Bild haben.
## Aufruf: godot --headless --path . --script res://tests/test_stuhl_blick.gd
const RICHTUNG := {"nord": Vector2i(0, -1), "sued": Vector2i(0, 1), "ost": Vector2i(1, 0), "west": Vector2i(-1, 0)}
const TISCHE := ["tisch", "rundtisch"]
const SITZE_DEKO := ["stuhl", "sessel"]
const SITZE_GRUNDRISS := ["E", "U", "V", "X"]
const OBJEKTE := ["P", "H", "K", "L", "M", "Y"]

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
		for d in liste:
			if d.kind in SITZE_DEKO:
				var r: Array = d.rect
				var feld := Vector2i(floori((float(r[0]) + float(r[2])) * 0.5 / Sim.SUB), floori((float(r[1]) + float(r[3])) * 0.5 / Sim.SUB))
				_pruefe_sitz(t, liste, "%s %s bei %s" % [id, d.kind, feld], feld, str(d.get("blick", "west")))
		_pruefe_grundriss(id, t, liste)
	print("Geprüft: %d Sitze" % _geprueft)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Sitzmöbel der Karte blicken so, wie das Spiel sie stellt: gespeicherte Richtung, sonst nach den Wänden.
func _pruefe_grundriss(id: String, t: Dictionary, liste: Array) -> void:
	var karte: Array = t.get("map", [])
	for y in karte.size():
		for x in String(karte[y]).length():
			if not String(karte[y])[x] in SITZE_GRUNDRISS:
				continue
			var feld := Vector2i(x, y)
			var objekt := GebaeudeMoebel.objekt_bei(t, feld)
			var rechteck := [x * Sim.SUB, y * Sim.SUB, (x + 1) * Sim.SUB, (y + 1) * Sim.SUB]
			var blick := str(objekt.get("blick", ExecWelt.blick_name(ExecWelt.moebel_front(t, rechteck))))
			_pruefe_sitz(t, liste, "%s Sitz bei %s" % [id, feld], feld, blick)


func _pruefe_sitz(t: Dictionary, liste: Array, name: String, feld: Vector2i, blick: String) -> void:
	_geprueft += 1
	var bezeichnung := "%s blickt %s" % [name, blick]
	_check(RICHTUNG.has(blick) and GameData.MOEBEL_BILD["stuhl"].has(blick), "%s: unbekannte Blickrichtung" % bezeichnung)
	if not RICHTUNG.has(blick):
		return
	var wand := false
	for k in [1, 2]:
		var ziel: Vector2i = feld + RICHTUNG[blick] * k
		var code := Sim.plan_tile(t, ziel * Sim.SUB + Vector2i(Sim.SUB / 2, Sim.SUB / 2))
		if code in OBJEKTE or _tisch_in_deko(liste, ziel):
			return
		wand = wand or code in ["W", "D", "F", "o"]
	_check(not wand, "%s: schaut auf eine Wand statt in den Raum oder zu einem Objekt" % bezeichnung)
