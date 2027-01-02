extends SceneTree
## Prüft den feinen Grundriss (2D): Einrichtung, Vitrinen, Türen, Fenster und Treppen überschneiden
## sich nicht untereinander und nicht mit Wänden. Böden ("." und "o") zählen nicht.
## Raster: alle Flächen liegen auf Feldgrenzen. Türen und Fenster sind genau 1 Feld groß und sitzen in einer Wandlinie.
## Aufruf: godot --headless --path . --script res://tests/test_ueberlappung_2d.gd
var _fails := 0

## Grundrisscodes, die einen eigenen Platz belegen (ohne Wand-Umriss, ohne Boden).
const BELEGT := ["C", "S", "H", "R", "Z", "P", "G", "K", "T", "D", "F"]
## Öffnungen liegen absichtlich in der Wandlinie (Tür, Fenster); die Kassenschublade steht absichtlich auf dem Tresen.
const OEFFNUNGEN := ["D", "F"]
## Gebäude, die noch nicht auf das Raster umgestellt sind (halbe Felder bei Wänden, Türen, Fenstern).
## Ihre Rasterprüfung läuft, wenn der Umbau gemacht ist; dann aus dieser Liste nehmen.
const NOCH_NICHT_UMGESTELLT := ["testhaus"]

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

func _ueberlappt(a: Array, b: Array) -> bool:
	# Rechtecke im Unterfeld-Raster: [x0, y0, x1, y1]; Berührung an der Kante zählt nicht
	return int(a[0]) < int(b[2]) and int(b[0]) < int(a[2]) and int(a[1]) < int(b[3]) and int(b[1]) < int(a[3])

## Die Kasse (K) darf auf dem Tresen (H) oder auf einem Tisch liegen, sonst überschneidet nichts.
func _auf_theke(a: Array, b: Array) -> bool:
	var paar := [str(a[4]), str(b[4])]
	return paar.has("K") and (paar.has("H") or paar.has("tisch"))

## Anzahl der Flächen, die nicht auf Feldgrenzen liegen.
func _nicht_auf_raster(paint: Array) -> int:
	var n := 0
	for r in paint:
		for k in range(4):
			if int(r[k]) % Sim.SUB != 0:
				n += 1
				break
	return n

## Türen und Fenster: genau 1 Feld groß, und links und rechts (oder oben und unten) liegt Wand.
## Eine Glasfront ist eine Reihe Fenster-Felder in der Wandlinie. Sie ist erlaubt, wenn die Wand an beiden Enden weitergeht.
func _oeffnungs_fehler(sim: Sim, paint: Array) -> Array:
	var fehler := []
	for r in paint:
		var code := str(r[4])
		if code != "D" and code != "F":
			continue
		var breite := int(r[2]) - int(r[0])
		var tiefe := int(r[3]) - int(r[1])
		var lage := "%s bei %s" % [code, str(Vector2i(int(r[0]) / Sim.SUB, int(r[1]) / Sim.SUB))]
		if code == "F" and (breite > Sim.SUB or tiefe > Sim.SUB):
			var schritt := Vector2i(Sim.SUB, 0) if breite > tiefe else Vector2i(0, Sim.SUB)
			var anfang := Vector2i(int(r[0]), int(r[1]))
			var ende := Vector2i(int(r[2]) - Sim.SUB, int(r[3]) - Sim.SUB)
			if sim.ftile(anfang - schritt) != "W" or sim.ftile(ende + schritt) != "W":
				fehler.append("%s: Glasfront endet nicht an Wand" % lage)
			continue
		if breite != Sim.SUB or tiefe != Sim.SUB:
			fehler.append("%s: %dx%d Unterfelder, erwartet ein Feld" % [lage, breite, tiefe])
			continue
		var mitte := Vector2i(int(r[0]) + Sim.SUB / 2, int(r[1]) + Sim.SUB / 2)
		var quer := sim.ftile(mitte + Vector2i(-Sim.SUB, 0)) == "W" and sim.ftile(mitte + Vector2i(Sim.SUB, 0)) == "W"
		var laengs := sim.ftile(mitte + Vector2i(0, -Sim.SUB)) == "W" and sim.ftile(mitte + Vector2i(0, Sim.SUB)) == "W"
		if not (quer or laengs):
			fehler.append("%s: keine Wand links und rechts oder oben und unten" % lage)
	return fehler

## Ein Wandbild liegt an einer Wand, wenn sein Rechteck eine Wandkante berührt und sich mit ihr überlappt.
func _an_wand(rect: Array, waende: Array) -> bool:
	for w in waende:
		var senkrecht := (int(rect[2]) == int(w[0]) or int(rect[0]) == int(w[2])) and int(rect[1]) < int(w[3]) and int(w[1]) < int(rect[3])
		var waagerecht := (int(rect[3]) == int(w[1]) or int(rect[1]) == int(w[3])) and int(rect[0]) < int(w[2]) and int(w[0]) < int(rect[2])
		if senkrecht or waagerecht:
			return true
	return false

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
		# Einrichtung aus der DEKO-Liste (Stühle, Pflanzen, Tische) belegt Felder wie Beute. Bilder hängen an der Wand.
		var bilder_ohne_wand := 0
		for e in GameData.DEKO.get(tid, []):
			if String(e.kind) == "bild":
				if not _an_wand(e.rect, waende):
					bilder_ohne_wand += 1
			elif not GebaeudeDeko.ist_flach(e) and not GebaeudeDeko.ist_auflage(e):  # auf Teppichen und Theken darf etwas liegen
				belegt.append(e.rect + [String(e.kind)])
		_check(bilder_ohne_wand == 0, "%s: Wandbilder liegen an einer Wand (%d ohne Wand)" % [tid, bilder_ohne_wand])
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
		if NOCH_NICHT_UMGESTELLT.has(tid):
			print("  %s: noch nicht auf das Raster umgestellt, Rasterprüfung ausgesetzt" % tid)
			continue
		var sim := Sim.create(t, [], {}, GameData.car_now("limo", 85.0))
		var unrein := _nicht_auf_raster(paint)
		_check(unrein == 0, "%s: alle Flächen liegen auf Feldgrenzen (%d nicht)" % [tid, unrein])
		var oeff := _oeffnungs_fehler(sim, paint)
		for f in oeff.slice(0, 3):
			print("  " + str(f))
		_check(oeff.is_empty(), "%s: Türen und Fenster sind 1 Feld groß und sitzen in einer Wand (%d Fehler)" % [tid, oeff.size()])
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
