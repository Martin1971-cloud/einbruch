extends SceneTree
## Prüft den feinen Grundriss (2D): Einrichtung, Vitrinen, Türen, Fenster und Treppen überschneiden
## sich nicht untereinander und nicht mit Wänden. Böden ("." und "o") zählen nicht.
## Aufruf: godot --headless --path . --script res://tests/test_ueberlappung_2d.gd
var _fails := 0

## Grundrisscodes, die einen eigenen Platz belegen (ohne Wand-Umriss, ohne Boden).
const BELEGT := ["C", "S", "H", "R", "Z", "P", "K", "T", "D", "F"]
## Öffnungen liegen absichtlich in der Wandlinie (Tür, Fenster); die Kassenschublade steht absichtlich auf dem Tresen.
const OEFFNUNGEN := ["D", "F"]

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

func _ueberlappt(a: Array, b: Array) -> bool:
	# Rechtecke im Unterfeld-Raster: [x0, y0, x1, y1]; Berührung an der Kante zählt nicht
	return int(a[0]) < int(b[2]) and int(b[0]) < int(a[2]) and int(a[1]) < int(b[3]) and int(b[1]) < int(a[3])

## Die Kasse (K) darf auf dem Tresen (H) liegen, sonst überschneidet nichts.
func _auf_theke(a: Array, b: Array) -> bool:
	var paar := [str(a[4]), str(b[4])]
	return paar.has("K") and paar.has("H")

func _initialize() -> void:
	for t in GameData.TARGETS.values():
		if not t.has("fine"):
			continue
		var tid := str(t.get("id", ""))
		var paint: Array = Sim.fine_spec(t).paint
		var belegt: Array = []
		var waende: Array = []
		for r in paint:
			if String(r[4]) == "W":
				waende.append(r)
			elif String(r[4]) in BELEGT:
				belegt.append(r)
		var paare := 0
		var wand := 0
		for i in range(belegt.size()):
			for j in range(i + 1, belegt.size()):
				if _ueberlappt(belegt[i], belegt[j]) and not _auf_theke(belegt[i], belegt[j]):
					paare += 1
					if paare <= 3:
						print("  %s: %s %s überschneidet %s %s" % [tid, str(belegt[i][4]), str(belegt[i].slice(0, 4)), str(belegt[j][4]), str(belegt[j].slice(0, 4))])
			for w in waende:
				if String(belegt[i][4]) not in OEFFNUNGEN and _ueberlappt(belegt[i], w):
					wand += 1
					if wand <= 3:
						print("  %s: %s %s steckt in der Wand %s" % [tid, str(belegt[i][4]), str(belegt[i].slice(0, 4)), str(w.slice(0, 4))])
		_check(paare == 0, "%s: keine zwei Objekte überschneiden sich (%d Paare)" % [tid, paare])
		_check(wand == 0, "%s: kein Objekt steckt in einer Wand (%d Fälle)" % [tid, wand])
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
