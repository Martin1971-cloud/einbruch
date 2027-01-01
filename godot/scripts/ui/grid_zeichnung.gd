class_name GridZeichnung
extends GridKern

const BODEN_KACHEL_FELDER := 4.0  # Felder, über die sich ein Bodenbild wiederholt
const WALL_KORPER := Color(0.2, 0.23, 0.31)  # dunkler Körper eines Wandfelds im Grundriss
const NOTIZ_GRUEN := Color(0.47, 0.8, 0.36)  # geklärte Nummern, wie die Zettel der Notizwand
const NOTIZ_ROT := Color(0.85, 0.2, 0.17)
const NOTIZ_SCHRIFT := Color(0.1, 0.07, 0.03)
## Rasteransicht, Zeichnung: Grundriss, Etagen, Wände, Alarm, Figuren, Kegel.

## Rechteck in Unterfeldern (wie in Sim.paint) auf den Bildschirm.
func _frect(x0: float, y0: float, x1: float, y1: float) -> Rect2:
	var sb := float(Sim.SUB)
	return Rect2(_origin + Vector2(x0 * _cw / sb, y0 * _ch / sb), Vector2((x1 - x0) * _cw / sb, (y1 - y0) * _ch / sb))

## Feiner Grundriss: Innenraum, Wände, Fenster, Türen und Vitrinen als Rechtecke.
## Mauerstück als dünne Linie (25 cm) auf der Mittelachse. Richtung aus den Nachbarn: Wände laufen
## in Richtung der Wand-Nachbarn, Ecken und Einzelstücke nach der Form.
func _wall_line(r: Array, rect: Rect2) -> Rect2:
	var t := 0.25 * sqrt(_cw * _ch)
	var x0 := int(r[0])
	var y0 := int(r[1])
	var x1 := int(r[2])
	var y1 := int(r[3])
	var mx := (x0 + x1) / 2
	var my := (y0 + y1) / 2
	# Die Form entscheidet: ein langes Wandstück liegt in seiner Längsrichtung. Nur bei einem
	# quadratischen Feld helfen die Nachbarn. Außerhalb des Grundrisses zählt das als Wand, deshalb
	# kein Nachbarschluss am Rand.
	var vertical: bool
	if rect.size.x != rect.size.y:
		vertical = rect.size.y > rect.size.x
	else:
		var up := Sim.plan_tile(target, Vector2i(mx, y0 - 1)) == "W" or Sim.plan_tile(target, Vector2i(mx, y1)) == "W"
		var side := Sim.plan_tile(target, Vector2i(x0 - 1, my)) == "W" or Sim.plan_tile(target, Vector2i(x1, my)) == "W"
		vertical = up and not side
	var c := rect.get_center()
	if vertical:
		return Rect2(c.x - t * 0.5, rect.position.y, t, rect.size.y)
	return Rect2(rect.position.x, c.y - t * 0.5, rect.size.x, t)

## Tür oder Fenster liegt in der Mauer: so breit wie die Mauerlinie, damit es nicht über die Außenwand ragt.
## Die Richtung kommt von der Mauerlinie, in der die Öffnung liegt.
func oeffnungs_streifen(rect: Rect2, wandlinien: Array) -> Rect2:
	var t := 0.25 * sqrt(_cw * _ch)
	var c := rect.get_center()
	# Form entscheidet: hochkant ist senkrecht, quer ist waagerecht. Bei einem Quadrat zählt die Mauer
	# an derselben Stelle. Die Öffnung kann zwischen zwei Mauerstücken liegen, deshalb hier nicht
	# nach dem Mittelpunkt in einer Mauerlinie suchen.
	var senkrecht: bool
	if rect.size.x != rect.size.y:
		senkrecht = rect.size.y > rect.size.x
	else:
		senkrecht = false
		for wl in wandlinien:
			if wl.size.y > wl.size.x and absf(wl.get_center().x - c.x) < 0.5:
				senkrecht = true
	if senkrecht:
		return Rect2(c.x - t * 0.5, rect.position.y, t, rect.size.y)
	return Rect2(rect.position.x, c.y - t * 0.5, rect.size.x, t)

## Rechteck der Limousine auf dem Bildschirm (für Zeichnung und Klick).
## Trefferfläche des Wagens: die gezeichnete Limousine plus das Feld davor, auf dem die Person einsteigt.
## Ohne das Feld träfe ein Klick auf die Mitte des Einstiegsfelds die Limousine nicht.
func _car_treffer(ex: Vector2i) -> Rect2:
	var feld := Rect2(_c(ex) - Vector2(_cw, _ch) * 0.5, Vector2(_cw, _ch))
	return _car_rect(ex).merge(feld)

func _car_rect(ex: Vector2i) -> Rect2:
	var out := _car_out(ex)
	var center := _c(ex) + Vector2(out.x * 2.5 * _cw, out.y * 2.5 * _ch)
	var along := 4.2 * (_cw if out.x != 0.0 else _ch)
	var across := 1.6 * (_ch if out.x != 0.0 else _cw)
	return Rect2(center - Vector2(along, across) * 0.5, Vector2(along, across)) if out.x != 0.0 else Rect2(center - Vector2(across, along) * 0.5, Vector2(across, along))

func _draw_car(ex: Vector2i) -> void:
	var out := _car_out(ex)
	var body := _car_rect(ex)
	var center := body.get_center()
	var along := body.size.x if out.x != 0.0 else body.size.y
	var across := body.size.y if out.x != 0.0 else body.size.x
	draw_rect(Rect2(body.position + Vector2(2, 3), body.size), Color(0, 0, 0, 0.35))
	draw_rect(body, Color(0.08, 0.08, 0.1))
	draw_rect(body.grow(-across * 0.12), Color(0.35, 0.5, 0.62, 0.9))
	# Scheinwerfer zum Gebäude
	var front := center - out * along * 0.5
	draw_circle(front + Vector2(-out.y, out.x) * across * 0.3, _cell * 0.1, Color(1, 1, 0.8))
	draw_circle(front - Vector2(-out.y, out.x) * across * 0.3, _cell * 0.1, Color(1, 1, 0.8))
	_text_center(center + Vector2(0, -across * 0.5 - _cell * 0.3), Texte.t(GameData.name_von("fluchtwagen")), Color(0.97, 0.85, 0.5), maxf(9.0, _cell * 0.36))

## Mittellinien aller Mauerstücke (je W-Feld), in der Reihenfolge des Grundrisses.
func _wand_linien(spec: Dictionary) -> Array:
	var lines := []
	for r in spec.paint:
		if String(r[4]) == "W":
			lines.append(_wall_line(r, _frect(float(r[0]), float(r[1]), float(r[2]), float(r[3]))))
	return lines

## Wand im Grundriss, innerhalb des Gebäudes. Außerhalb zählt nicht als Wand, sonst ragt ein Balken über die Außenkante.
func _ist_wand_nachbar(f: Vector2i) -> bool:
	if f.x < 0 or f.y < 0 or f.x >= int(target.fine.w) or f.y >= int(target.fine.h):
		return false
	return Sim.plan_tile(target, f) == "W"

## Wandbild (Gemälde): ein Rahmen an der Wandseite des Feldes, damit man die Bilder schon im Grundriss sieht.
func _wandbild_zeichnen(pos: Vector2i) -> void:
	var feld := Rect2(_c(pos) - Vector2(_cw, _ch) * 0.5, Vector2(_cw, _ch))
	var mitte := pos * Sim.SUB + Vector2i(Sim.SUB / 2, Sim.SUB / 2)
	var rahmen := 0.12 * _cw
	var lang := 0.7 * _cw
	var rand := 0.15 * _cw
	var seite := ""
	if _ist_wand_nachbar(mitte + Vector2i(-Sim.SUB, 0)):
		seite = "links"
	elif _ist_wand_nachbar(mitte + Vector2i(Sim.SUB, 0)):
		seite = "rechts"
	elif _ist_wand_nachbar(mitte + Vector2i(0, -Sim.SUB)):
		seite = "oben"
	elif _ist_wand_nachbar(mitte + Vector2i(0, Sim.SUB)):
		seite = "unten"
	if seite == "":
		return
	var b: Rect2
	match seite:
		"links":
			b = Rect2(feld.position.x + 0.04 * _cw, feld.position.y + rand, rahmen, lang)
		"rechts":
			b = Rect2(feld.end.x - 0.04 * _cw - rahmen, feld.position.y + rand, rahmen, lang)
		"oben":
			b = Rect2(feld.position.x + rand, feld.position.y + 0.04 * _cw, lang, rahmen)
		_:
			b = Rect2(feld.position.x + rand, feld.end.y - 0.04 * _cw - rahmen, lang, rahmen)
	draw_rect(b, Color(0.8, 0.62, 0.25))
	draw_rect(b.grow(-rahmen * 0.25), Color(0.93, 0.9, 0.82))

## Balken eines Wandstücks. Ein Stück über ein Feld zeigt in jede Richtung, in der die Nachbarn Wand sind,
## bis zur Feldkante. So stoßen Wandstücke an jeder Ecke und an jedem Knick zusammen. Lange Stücke bleiben
## bei ihrer Richtung und Länge.
func _wand_balken(r: Array, rect: Rect2) -> Array:
	if rect.size.x != rect.size.y:
		return [_wall_line(r, rect)]
	var t := 0.25 * sqrt(_cw * _ch)
	var c := rect.get_center()
	var mitte := Vector2i(int(r[0]) + Sim.SUB / 2, int(r[1]) + Sim.SUB / 2)
	var step := Sim.SUB
	var links := _ist_wand_nachbar(mitte + Vector2i(-step, 0))
	var rechts := _ist_wand_nachbar(mitte + Vector2i(step, 0))
	var oben := _ist_wand_nachbar(mitte + Vector2i(0, -step))
	var unten := _ist_wand_nachbar(mitte + Vector2i(0, step))
	var balken := []
	if links or rechts or not (oben or unten):
		var x0 := rect.position.x if links else c.x - t * 0.5
		var x1 := rect.end.x if rechts else c.x + t * 0.5
		balken.append(Rect2(x0, c.y - t * 0.5, x1 - x0, t))
	if oben or unten or not (links or rechts):
		var y0 := rect.position.y if oben else c.y - t * 0.5
		var y1 := rect.end.y if unten else c.y + t * 0.5
		balken.append(Rect2(c.x - t * 0.5, y0, t, y1 - y0))
	return balken

## Bodenbild über ein Rechteck legen: jedes Feld zeigt seinen Ausschnitt des Bildes, und das Bild wiederholt
## sich alle BODEN_KACHEL_FELDER Felder. So wird das Bild nie über mehrere Felder gestreckt.
func _boden_kacheln(r: Rect2, bild: Texture2D) -> void:
	var kante := float(bild.get_width()) / BODEN_KACHEL_FELDER
	var ersteZelle := Vector2i(floori((r.position.x - _origin.x) / _cw), floori((r.position.y - _origin.y) / _ch))
	var letzteZelle := Vector2i(ceili((r.end.x - _origin.x) / _cw), ceili((r.end.y - _origin.y) / _ch))
	for cy in range(ersteZelle.y, letzteZelle.y):
		for cx in range(ersteZelle.x, letzteZelle.x):
			var zelle := Rect2(_origin + Vector2(cx * _cw, cy * _ch), Vector2(_cw, _ch))
			var teil := zelle.intersection(r)
			if teil.size.x <= 0.0 or teil.size.y <= 0.0:
				continue
			var anteil := (teil.position - zelle.position) / Vector2(_cw, _ch)
			var quelle := Rect2(
				fposmod(float(cx), BODEN_KACHEL_FELDER) * kante + anteil.x * kante,
				fposmod(float(cy), BODEN_KACHEL_FELDER) * kante + anteil.y * kante,
				teil.size.x / _cw * kante, teil.size.y / _ch * kante)
			draw_texture_rect_region(bild, teil, quelle)

## Alle Wandbalken für die Zeichnung. Jeder Balken endet an der Feldkante seines Nachbarn, dadurch stoßen Ecken
## und Knicke ohne Lücke zusammen. Diese Funktion nutzt auch die Prüfung.
## Lange Wandstücke werden feldweise gezeichnet, damit die Ecken an ihren Enden dieselbe Regel haben wie
## einzelne Felder. Danach werden gleich gerichtete, aneinanderstoßende Balken zu einem Stück vereinigt.
func _wand_zeichenbalken(spec: Dictionary) -> Array:
	var balken := []
	for r in spec.paint:
		if String(r[4]) != "W":
			continue
		if mini(int(r[2]) - int(r[0]), int(r[3]) - int(r[1])) < Sim.SUB:
			balken.append(_duenne_wand(r, spec.paint))
			continue
		for fy in range(int(r[1]), int(r[3]), Sim.SUB):
			for fx in range(int(r[0]), int(r[2]), Sim.SUB):
				var feld := [fx, fy, fx + Sim.SUB, fy + Sim.SUB]
				balken.append_array(_wand_balken(feld, _frect(fx, fy, fx + Sim.SUB, fy + Sim.SUB)))
	return _vereinige_balken(balken)

## Eine Wand, die dünner als ein Feld ist, bleibt ein Stück. Wo sie an eine Querwand stößt, reicht ihre Linie
## genau bis zu deren Außenkante, damit die Ecke geschlossen ist und nichts übersteht.
func _duenne_wand(r: Array, paint: Array) -> Rect2:
	var rect := _frect(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var linie := _wall_line(r, rect)
	var lang := 1 if rect.size.y > rect.size.x else 0  # Achse, auf der die Wand läuft (0 = x, 1 = y)
	var halb := 0.5 * linie.size[1 - lang]
	var von := linie.position[lang]
	var bis := linie.end[lang]
	for q in paint:
		if String(q[4]) != "W":
			continue
		var quer := _frect(float(q[0]), float(q[1]), float(q[2]), float(q[3]))
		if (quer.size.y > quer.size.x) == (lang == 1) or not quer.grow(1.0).intersects(rect):
			continue
		var mitte := _wall_line(q, quer).get_center()[lang]
		if absf(mitte - rect.position[lang]) <= quer.size[lang]:
			von = mitte - halb
		if absf(mitte - rect.end[lang]) <= quer.size[lang]:
			bis = mitte + halb
	linie.position[lang] = von
	linie.size[lang] = bis - von
	return linie

## Zwei Balken derselben Richtung, die sich berühren, werden zu einem langen Balken.
func _vereinige_balken(balken: Array) -> Array:
	var out := []
	for b in balken:
		var vereinigt := false
		for i in range(out.size()):
			var o: Rect2 = out[i]
			var waagerecht: bool = b.size.x > b.size.y and o.size.x > o.size.y
			var senkrecht: bool = b.size.x <= b.size.y and o.size.x <= o.size.y
			if waagerecht and is_equal_approx(o.position.y, b.position.y) and is_equal_approx(o.size.y, b.size.y) \
					and (is_equal_approx(o.end.x, b.position.x) or is_equal_approx(b.end.x, o.position.x)):
				out[i] = o.merge(b)
				vereinigt = true
				break
			if senkrecht and is_equal_approx(o.position.x, b.position.x) and is_equal_approx(o.size.x, b.size.x) \
					and (is_equal_approx(o.end.y, b.position.y) or is_equal_approx(b.end.y, o.position.y)):
				out[i] = o.merge(b)
				vereinigt = true
				break
		if not vereinigt:
			out.append(b)
	return out

func _draw_fine(spec: Dictionary) -> void:
	var balken := _wand_zeichenbalken(spec)
	var lines := _wand_linien(spec)
	for r in spec.paint:
		_zeichne_feld(r, _frect(float(r[0]), float(r[1]), float(r[2]), float(r[3])), lines)
	# Wände zuletzt: erst alle Umrisse, dann alle Flächen, damit Stücke ohne Naht zusammenstoßen
	_draw_deko()
	for b in balken:
		draw_rect(b.grow(1.0), Color(0.08, 0.09, 0.14))
	for b in balken:
		draw_rect(b, WALL_TOP)

# Ein Feld des Grundrisses nach seinem Code: Boden, Öffnungen, Vitrinen, Tresore und Kassen, sonst Einrichtung.
func _zeichne_feld(r: Array, rect: Rect2, lines) -> void:
	match String(r[4]):
		".":
			_tile(rect, GameData.oberflaeche(target, "boden"), 0, 0)
		"W":
			# Die Wand füllt das ganze Feld (1 m). Der helle Balken kommt danach aus _wand_zeichenbalken.
			draw_rect(rect, WALL_KORPER)
		"F":
			_zeichne_fenster(r, rect, lines)
		"D":
			_zeichne_tuer(r, rect, lines)
		"T":
			_zeichne_treppe(rect)
		"C":
			# Vitrine: Deckel zu oder offen. Sie ist nur gut einen halben Meter tief, darum liegt Boden darunter
			_tile(rect, GameData.oberflaeche(target, "boden"), 0, 0)
			_tex_in(rect, _zustand("vitrine_offen" if _obj_offen(_anker(r)) else "vitrine_zu"))
		"S", "K":
			# Tresor und Kasse: Bild aus dem 3D-Modell, zu oder offen
			var typ: String = GameData.MOEBEL_TYP_FUER_CODE[String(r[4])]
			_tex_in(rect, _zustand(typ + ("_offen" if _obj_offen(_anker(r)) else "_zu")))
		_:
			_zeichne_einrichtung(String(r[4]), rect)

# Fenster: intakt, oder zerbrochen wenn die Scheibe offen ist
func _zeichne_fenster(r: Array, rect: Rect2, lines) -> void:
	var anc_w := _anker(r)
	_tex_in(oeffnungs_streifen(rect, lines), _zustand("fenster_zerbrochen" if _is_open(anc_w.x, anc_w.y) else "fenster_intakt"))

# Tür: zu oder offen, je nach Zustand der Tür
func _zeichne_tuer(r: Array, rect: Rect2, lines) -> void:
	var anc := _anker(r)
	var stamm: String = GameData.TUER_ZUSTAND_2D.get(_tuer_id_at(anc), "tuer")
	_tex_in(oeffnungs_streifen(rect, lines), _zustand(stamm + ("_offen" if _is_open(anc.x, anc.y) else "_zu")))

# Treppe: Stufen als Striche, deutlich vom Boden abgesetzt
func _zeichne_treppe(rect: Rect2) -> void:
	draw_rect(rect, Color(0.42, 0.34, 0.24))
	for k in range(1, 5):
		var sy := rect.position.y + rect.size.y * float(k) / 5.0
		draw_line(Vector2(rect.position.x + 2.0, sy), Vector2(rect.end.x - 2.0, sy), Color(0.95, 0.85, 0.6), maxf(1.0, _cell * 0.05))
	draw_rect(rect, GOLD, false, 1.0)

# Einrichtung ohne Öffnung: Tresen, Schränke, Möbel und Poly-Haven-Varianten
func _zeichne_einrichtung(code: String, rect: Rect2) -> void:
	match code:
		"H":
			# Tresen: dunkles Holz, damit er nicht wie eine Vitrine oder ein Durchgang wirkt
			draw_rect(rect, Color(0.36, 0.22, 0.13))
			draw_rect(rect, Color(0.5, 0.33, 0.2), false, 2.0)
		"G":
			# Glasschrank: dunkles Holz mit heller Glasfläche, damit er nicht wie eine Vitrine mit Deckel wirkt
			draw_rect(rect, Color(0.42, 0.28, 0.17))
			draw_rect(rect.grow(-rect.size.x * 0.12), Color(0.7, 0.82, 0.86))
			draw_rect(rect, GOLD, false, 1.0)
		"R":
			# Regal ohne Beute: dunkles Holz mit zwei Böden
			draw_rect(rect, Color(0.42, 0.28, 0.17))
			for k in range(1, 3):
				var ry := rect.position.y + rect.size.y * float(k) / 3.0
				draw_line(Vector2(rect.position.x + 2.0, ry), Vector2(rect.end.x - 2.0, ry), Color(0.55, 0.4, 0.26), maxf(1.0, _cell * 0.05))
			draw_rect(rect, GOLD, false, 1.0)
		"Z":
			# Zeitungsständer: grauer Ständer mit Zeitungen
			draw_rect(rect, Color(0.6, 0.14, 0.1))
			draw_rect(rect.grow(-rect.size.x * 0.18), Color(0.98, 0.97, 0.92))
			draw_rect(rect, GOLD, false, 1.0)
		"P":
			# Schreibtisch ohne Beute: helle Platte
			draw_rect(rect, Color(0.55, 0.4, 0.26))
			draw_rect(rect.grow(-rect.size.x * 0.12), Color(0.62, 0.46, 0.3))
			draw_rect(rect, GOLD, false, 1.0)
		"E":
			# Sessel: rotbraunes Polster mit hellerer Sitzfläche
			draw_rect(rect, Color(0.55, 0.22, 0.22))
			draw_rect(rect.grow(-rect.size.x * 0.2), Color(0.7, 0.35, 0.35))
			draw_rect(rect, GOLD, false, 1.0)
		"U":
			# Stuhl: kleiner Holzsitz, damit er nicht wie ein Tisch wirkt
			draw_rect(rect.grow(-rect.size.x * 0.25), Color(0.5, 0.35, 0.22))
			draw_rect(rect.grow(-rect.size.x * 0.25), GOLD, false, 1.0)
		"L":
			# Tisch: helle Holzplatte
			draw_rect(rect, Color(0.55, 0.4, 0.26))
			draw_rect(rect.grow(-rect.size.x * 0.12), Color(0.62, 0.46, 0.3))
			draw_rect(rect, GOLD, false, 1.0)
		"M":
			# Rundtisch: runde Platte
			draw_circle(rect.get_center(), rect.size.x * 0.45, Color(0.55, 0.4, 0.26))
			draw_arc(rect.get_center(), rect.size.x * 0.45, 0.0, TAU, 32, GOLD, 1.0)
		"N":
			# Pflanze: grüner Busch in der Feldmitte
			draw_circle(rect.get_center(), rect.size.x * 0.32, Color(0.25, 0.5, 0.25))
			draw_arc(rect.get_center(), rect.size.x * 0.32, 0.0, TAU, 32, GOLD, 1.0)
		"V", "X", "Y", "A":
			# Poly-Haven-Varianten: wie die Möbel daneben, aber mit hellem Rand, damit man sie unterscheidet
			draw_rect(rect.grow(-rect.size.x * 0.1), Color(0.5, 0.5, 0.55))
			draw_rect(rect.grow(-rect.size.x * 0.1), Color(0.9, 0.9, 0.95), false, 2.0)

## Farben der Einrichtung im Grundriss, nach Art des Stücks
const DEKO_FARBE := {"tisch": Color(0.55, 0.37, 0.2), "stuhl": Color(0.45, 0.27, 0.14),"pflanze": Color(0.2, 0.55, 0.25), "rundtisch": Color(0.55, 0.37, 0.2), "sessel": Color(0.45, 0.12, 0.14), "bild":Color(0.85, 0.7, 0.35), "regal": Color(0.4, 0.28, 0.16),
	"standuhr": Color(0.45, 0.27, 0.14), "teppich": Color(0.45, 0.1, 0.1, 0.45),
	"teppich_laeufer": Color(0.15, 0.3, 0.35, 0.45), "regal_keramik": Color(0.4, 0.28, 0.16), "regal_messing": Color(0.4, 0.28, 0.16), "regal_buecher": Color(0.4, 0.28, 0.16),
	"buestensockel": Color(0.8, 0.78, 0.72), "pferdesockel": Color(0.6, 0.45, 0.25), "spiegel": Color(0.7, 0.8, 0.85), "fass": Color(0.5, 0.33, 0.18),
	"koffer": Color(0.5, 0.33, 0.18), "schachtisch": Color(0.55, 0.37, 0.2), "schiffstisch": Color(0.55, 0.37, 0.2)}

## Einrichtung ohne Beute (DEKO-Liste): nur zur Ansicht, im Grundriss als Symbol in ihrem Feld.
## Runde Stücke (Tisch, Pflanze) als Kreis, die übrigen als Rechteck.
func _draw_deko() -> void:
	for e in GameData.DEKO.get(str(target.get("id", "")), []):
		var r: Array = e.rect
		var rect := _frect(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		var farbe: Color = DEKO_FARBE.get(String(e.kind), Color(0.5, 0.5, 0.5))
		if String(e.kind) == "rundtisch" or String(e.kind) == "pflanze":
			draw_circle(rect.get_center(), minf(rect.size.x, rect.size.y) * 0.4, farbe)
		else:
			draw_rect(rect.grow(-rect.size.x * 0.15), farbe)

## Zustandsbild aus assets/objekte/zustand/2d (Draufsicht), einmal geladen.
func _zustand(name: String) -> Texture2D:
	var key := "zustand_" + name
	if not _tiles.has(key):
		var path := "res://assets/objekte/zustand/2d/%s.png" % name
		_tiles[key] = load(path) if ResourceLoader.exists(path) else null
	return _tiles[key]

## Bild in ein Rechteck einpassen. Ist das Rechteck hochkant, wird das Bild um 90° gedreht.
func _tex_in(r: Rect2, tex: Texture2D) -> void:
	if tex == null:
		draw_rect(r, GLASS)
		return
	if r.size.y > r.size.x:
		draw_set_transform(r.get_center(), PI * 0.5, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-r.size.y * 0.5, -r.size.x * 0.5, r.size.y, r.size.x), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(tex, r, false)

## Zelle eines Unterfeld-Rechtecks (Mitte des Rechtecks).
func _anker(r: Array) -> Vector2i:
	return Vector2i(floori((float(r[0]) + float(r[2])) * 0.5 / Sim.SUB), floori((float(r[1]) + float(r[3])) * 0.5 / Sim.SUB))

## Ist das Schloss (Vitrine, Safe) an dieser Zelle offen?
func _obj_offen(c: Vector2i) -> bool:
	return bool(_obj_at(c.x, c.y).get("open", false))

func _tile_tex(name: String) -> Texture2D:
	if not _tiles.has(name):
		var path := "res://assets/tiles/%s.png" % name
		_tiles[name] = load(path) if ResourceLoader.exists(path) else null
	return _tiles[name]

func _tile(r: Rect2, name: String, x: int, y: int) -> void:
	if FLAT:
		# Böden zeigen ihr Bild (von oben, also flach). Wände, Rasen und Fenster bleiben bei ihrer Farbe.
		if GameData.OBERFLAECHEN.get(name, {}).get("art", "") == "boden" and _tile_tex(name) != null:
			# Jedes Feld zeigt einen festen Ausschnitt des Bodenbildes, die Muster setzen sich über die Felder fort
			_boden_kacheln(r, _tile_tex(name))
			return
		draw_rect(r, FLAT_COL.get(name, Color(0.8, 0.84, 0.9)))
		draw_rect(r, Color(0.45, 0.52, 0.64, 0.35), false, 1.0)
		return
	var tex := _tile_tex(name)
	if tex == null:
		draw_rect(r, FLOOR_A)
		return
	var n := float(tex.get_width())
	var ox := floorf(_hash(x, y) * (n - 64.0))
	var oy := floorf(_hash(y, x) * (n - 64.0))
	draw_texture_rect_region(tex, r, Rect2(ox, oy, 64, 64))

## Andere Etagen werden verdeckt: jede Etage hat ihren eigenen Grundriss, die übrigen sind nicht zu sehen.
func _draw_dim_floors() -> void:
	if alle_etagen:
		return
	var act := _active_floor_idx()
	if act < 0:
		return
	var w: float = String(target.map[0]).length() * _cw
	for i in range(target.floors.size()):
		if i == act:
			continue
		var rows: Array = target.floors[i].rows
		var y0: float = _origin.y + float(rows[0]) * _ch
		var h: float = float(int(rows[1]) - int(rows[0])) * _ch
		draw_rect(Rect2(_origin.x, y0, w, h), Color(0.03, 0.05, 0.09, 1.0))

## Treppenhinweis: an jeder Treppe der gezeigten Etage steht, wo sie nach oben und wo nach unten führt.
func _draw_treppen_hinweis() -> void:
	var etagen: Array = []
	if alle_etagen:
		for i in range(target.get("floors", []).size()):
			etagen.append(i)
	elif _active_floor_idx() >= 0:
		etagen.append(_active_floor_idx())
	for h in _treppen_der_etagen(etagen):
		var cp := _pos_of(h.cell.x, h.cell.y)
		_text_center(cp + Vector2(0, _cell * h.lage), h.text, Color(0.6, 0.85, 1.0), _cell * 0.32)

## Die Treppenhinweise mehrerer Etagen zusammen.
func _treppen_der_etagen(etagen: Array) -> Array:
	var out: Array = []
	for e in etagen:
		out.append_array(GridZeichnung.treppen_hinweise(target, e))
	return out

## Beschriftung der Treppen einer Etage: [{cell, text, lage}]. Die Treppe steigt im Bild nach oben, darum steht am oberen
## Ende „oben“ und am unteren „unten“, unabhängig von den Namen der Etagen. lage verschiebt beide in einer Treppe aus nur einem Feld.
static func treppen_hinweise(ziel: Dictionary, etage: int) -> Array:
	var out: Array = []
	if not ziel.has("floors") or not ziel.has("treppen"):
		return out
	var gesehen := {}
	for paar in ziel.treppen:
		var a := Vector2i(int(paar[0]), int(paar[1]))
		var b := Vector2i(int(paar[2]), int(paar[3]))
		for paarteil in [[a, b], [b, a]]:
			if _etage_zeile(ziel, paarteil[0].y) != etage:
				continue
			if _etage_zeile(ziel, paarteil[1].y) < 0:
				continue
			var enden := _treppen_enden(ziel, paarteil[0])
			if gesehen.has(enden[0]):
				continue
			gesehen[enden[0]] = true
			var einzeln: bool = enden[0] == enden[1]
			out.append({"cell": enden[0], "text": Texte.t("grid.treppe_oben"), "lage": -0.25 if einzeln else 0.0})
			out.append({"cell": enden[1], "text": Texte.t("grid.treppe_unten"), "lage": 0.25 if einzeln else 0.0})
	return out

## Oberstes und unterstes Feld der Treppe, zu der das Feld gehört.
static func _treppen_enden(ziel: Dictionary, feld: Vector2i) -> Array:
	var oben := feld
	while oben.y > 0 and String(ziel.map[oben.y - 1])[oben.x] == "T":
		oben.y -= 1
	var unten := feld
	while unten.y + 1 < ziel.map.size() and String(ziel.map[unten.y + 1])[unten.x] == "T":
		unten.y += 1
	return [oben, unten]

## Index der Etage zu einer Kartenzeile (-1, wenn keine passt).
static func _etage_zeile(ziel: Dictionary, zeile: int) -> int:
	for i in range(ziel.floors.size()):
		var rows: Array = ziel.floors[i].rows
		if zeile >= int(rows[0]) and zeile < int(rows[1]):
			return i
	return -1

## Etagen: Trennlinie und Name am Anfang jeder Etage (nur wenn das Ziel Etagen hat).
func _draw_floors() -> void:
	if not target.has("floors"):
		return
	var w: float = String(target.map[0]).length() * _cw
	var font := ThemeDB.fallback_font
	for i in range(target.floors.size()):
		var fl: Dictionary = target.floors[i]
		var y: float = _origin.y + float(fl.rows[0]) * _ch
		if i > 0:
			draw_line(Vector2(_origin.x, y), Vector2(_origin.x + w, y), Color(0.97, 0.85, 0.55, 0.75), 2.0)
		# Ist nur eine Etage zu sehen, nennt sie schon der gedrückte Knopf oben links
		if alle_etagen or _active_floor_idx() < 0:
			draw_string(font, Vector2(_origin.x + 6, y + 18), Texte.t(str(fl.name)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.97, 0.85, 0.55, 0.9))

func _draw() -> void:
	if target.is_empty():
		return
	_layout()
	var rows: Array = target.map
	var frame := Rect2(_origin, Vector2(String(rows[0]).length() * _cw, rows.size() * _ch))
	var fine: Dictionary = Sim.fine_spec(target) if target.has("fine") else {}
	_zeichne_hintergrund()
	_zeichne_schatten(rows, fine)
	_zeichne_untergrund(rows, fine)
	if not fine.is_empty():
		_draw_fine(fine)
	_zeichne_tueren(rows, fine)
	_zeichne_raumnamen()
	# Außenrahmen
	draw_rect(frame, Color(0.9, 0.85, 0.7, 0.18), false, 2.0)

	_zeichne_wachen()
	_zeichne_sensoren()
	_draw_alarm()
	# Fluchtwagen am Ausgang: alle Einbrecherinnen starten hier und steigen hier wieder ein
	if target.points.has("fluchtwagen"):
		_draw_car(Sim._v2i(target.points["fluchtwagen"]))
	_zeichne_beute()
	_zeichne_wege()
	_zeichne_schritt_markierung()
	_zeichne_personen()
	_zeichne_notizen()
	if not _frame.is_empty():
		_draw_dynamic()


## Hintergrundbild, füllt die Fläche und ist etwas abgedunkelt.
func _zeichne_hintergrund() -> void:
	if backdrop != null:
		# Bild füllt die Fläche (gleichmäßig skaliert, Mitte sichtbar), etwas abgedunkelt
		var ts := backdrop.get_size()
		var k := maxf(size.x / ts.x, size.y / ts.y)
		var sz := ts * k
		draw_texture_rect(backdrop, Rect2((size - sz) * 0.5, sz), false, Color(backdrop_alpha, backdrop_alpha, backdrop_alpha + 0.05))


## Schatten des Gebäudes auf dem Rasen.
func _zeichne_schatten(rows: Array, fine: Dictionary) -> void:
	# Schatten des Gebäudes auf dem Rasen (mit feinem Grundriss entfällt er, die Wände sind dünn)
	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			if fine.is_empty() and (row.substr(x, 1) == "W" or row.substr(x, 1) == "F"):
				draw_rect(Rect2(_rect(x, y).position + Vector2(_cw * 0.1, _ch * 0.16), Vector2(_cw, _ch)), Color(0, 0, 0, 0.28))


## Boden, Wände, Fenster und Außenbereich je Feld.
func _zeichne_untergrund(rows: Array, fine: Dictionary) -> void:
	# Untergrund
	for y in range(rows.size()):
		var row2: String = rows[y]
		for x in range(row2.length()):
			var t := row2.substr(x, 1)
			var r := _rect(x, y)
			if not fine.is_empty() and t != "o":
				continue
			match t:
				"F":
					_tile(r, GameData.oberflaeche(target, "wand"), x, y)
					_tile(r.grow(-_cell * 0.14), "fenster", x, y)
					draw_line(r.position + Vector2(_cell * 0.5, _cell * 0.14), r.position + Vector2(_cell * 0.5, _cell * 0.86), Color(0.2, 0.25, 0.35, 0.8), 1.0)
					draw_rect(r.grow(-_cell * 0.14), Color(0.8, 0.92, 1.0, 0.8), false, 1.0)
				"W":
					_tile(r, GameData.oberflaeche(target, "wand"), x, y)
					draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(2.0, _cell * 0.12))), WALL_TOP)
					draw_rect(Rect2(r.position + Vector2(0, r.size.y - _cell * 0.1), Vector2(r.size.x, _cell * 0.1)), WALL_SHADOW)
				"o":
					if backdrop != null:
						continue   # außen kein Rasen: das Hintergrundbild bleibt sichtbar
					_tile(r, "rasen", x, y)
					var d := _hash(x, y)
					if d > 0.6:
						draw_circle(r.position + Vector2(_cell * d * 0.8 + 2, _cell * 0.6), _cell * 0.05, Color(0.3, 0.5, 0.35, 0.5))
				"D":
					draw_rect(r, FLOOR_A)
				_:
					_tile(r, GameData.oberflaeche(target, "boden"), x, y)
					# Dielen: horizontale Fugen in unregelmäßigem Abstand
					var k := _hash(x, y)
					draw_line(r.position + Vector2(0, _ch * (0.33 + k * 0.1)), r.position + Vector2(_cw, _ch * (0.33 + k * 0.1)), PLANK, 1.0)
					draw_line(r.position + Vector2(0, _ch * (0.72 - k * 0.12)), r.position + Vector2(_cw, _ch * (0.72 - k * 0.12)), PLANK, 1.0)


## Türen mit Schwung und Griff.
func _zeichne_tueren(rows: Array, fine: Dictionary) -> void:
	# Türen mit Schwung und Griff (mit feinem Grundriss sind sie oben gezeichnet)
	for y in range(rows.size()):
		var row3: String = rows[y]
		for x in range(row3.length()):
			if fine.is_empty() and row3.substr(x, 1) == "D":
				var c := _c(Vector2i(x, y))
				if _is_open(x, y):
					draw_arc(c, _cell * 0.5, 0, PI * 0.5, 12, Color(0.55, 0.36, 0.2, 0.7), 2.0)
					continue
				draw_rect(Rect2(_rect(x, y).position + Vector2(_cell * 0.1, _cell * 0.25), Vector2(_cell * 0.8, _cell * 0.5)), DOOR)
				draw_circle(c + Vector2(_cell * 0.22, 0), _cell * 0.07, GOLD)
				draw_arc(c, _cell * 0.5, 0, PI * 0.5, 12, Color(0.55, 0.36, 0.2, 0.35), 1.0)


## Raumnamen im Grundriss.
func _zeichne_raumnamen() -> void:
	# Raumnamen
	for room in target.get("rooms", []):
		var p := _c(room.pos)
		var txt: String = Texte.t(room.name)
		var fs := maxi(9, int(_cell * 0.4))
		var sz := ThemeDB.fallback_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(ThemeDB.fallback_font, p + Vector2(-sz.x * 0.5 + 1, fs * 0.35 + 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.05, 0.04, 0.03, 0.7))
		draw_string(ThemeDB.fallback_font, p + Vector2(-sz.x * 0.5, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.98, 0.9, 0.7, 0.9))


## Wachen: Standort, Sichtkreis und Runde, sobald man sie nachts beobachtet hat.
func _zeichne_wachen() -> void:
	for g in (target.guards if _frame.is_empty() and "nacht" in wissen else []):
		var start := _c(g.start)
		var vis := float(g.vision) * _cell
		draw_circle(start, vis, Color(RED, 0.08))
		draw_arc(start, vis, 0, TAU, 56, Color(RED, 0.35), 1.5)
		var route: Array = g.route
		for i in range(route.size()):
			_dashed(_c(route[i]), _c(route[(i + 1) % route.size()]), Color(RED, 0.8), 2.0)
		draw_circle(start + Vector2(1.5, 2), _cell * 0.36, Color(0, 0, 0, 0.35))
		draw_circle(start, _cell * 0.36, Color(0.9, 0.2, 0.2))
		draw_arc(start, _cell * 0.36, 0, TAU, 24, Color(1, 1, 1, 0.85), 1.5)


## Sensoren und Alarmpanel.
func _zeichne_sensoren() -> void:
	if not "informant" in wissen:
		return
	for s in target.sensors:
		var sp := _c(s.pos)
		draw_circle(sp, _cell * 0.7, Color(CYAN, 0.18))
		draw_circle(sp, _cell * 0.4, Color(CYAN, 0.35))
		draw_rect(Rect2(sp - Vector2(_cell * 0.2, _cell * 0.2), Vector2(_cell * 0.4, _cell * 0.4)), CYAN)
	if target.has("panel"):
		var pp := _c(target.panel.pos)
		draw_circle(pp, _cell * 0.7, Color(CYAN, 0.2))
		draw_rect(Rect2(pp - Vector2(_cell * 0.3, _cell * 0.3), Vector2(_cell * 0.6, _cell * 0.6)), Color(0.08, 0.16, 0.2))
		draw_rect(Rect2(pp - Vector2(_cell * 0.3, _cell * 0.3), Vector2(_cell * 0.6, _cell * 0.6)), CYAN, false, 2.0)


## Die Nummern der Notizwand an der Ecke ihrer Felder; die gewählte ist größer und rot. Sie zeigen nur an und fangen keinen Klick ab.
func _zeichne_notizen() -> void:
	var font := get_theme_default_font()
	for n in notizen:
		var p := _c([n.feld.x, n.feld.y]) - Vector2(_cw, _ch) * 0.42
		var r := _cell * (0.36 if n.gewaehlt else 0.28)
		draw_circle(p, r + 2.0, Color(0.14, 0.1, 0.05))
		draw_circle(p, r, NOTIZ_ROT if n.gewaehlt else NOTIZ_GRUEN)
		var fs := maxi(10, int(r * 1.3))
		draw_string(font, p + Vector2(-r, fs * 0.36), str(n.nr), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE if n.gewaehlt else NOTIZ_SCHRIFT)


## Text des Wertschilds. Ungefähr heißt auf 5.000 € gerundet, kleine Stücke feiner, damit nie „ca. 0 €“ erscheint.
func _wert_schild(wert: int) -> String:
	if not "tag" in wissen:
		return "0 €"
	if "informant" in wissen:
		return "%s €" % _grp_money(wert)
	var schritt := 5000 if wert >= 10000 else (500 if wert >= 1000 else 100)
	return "ca. %s €" % _grp_money(maxi(schritt, int(round(float(wert) / schritt)) * schritt))


## Beute mit Leuchten und Wertschild.
func _zeichne_beute() -> void:
	# Beute mit Leuchten
	for l in target.loot:
		# Dekoration: wie eine Vitrine im Grundriss (Kachel), ohne Wert und Goldring
		if l.get("leer", false):
			continue
		# Hinweis nur, solange die Beute noch im Objekt liegt (Planung immer)
		if not _frame.is_empty() and str(_frame.get("loot", {}).get(l.id, "ROOM")) != "ROOM":
			continue
		# Jedes Objekt steht von Beginn an im Grundriss, unabhängig von der Ermittlung. Die Ermittlung bestimmt nur
		# den Wert (siehe unten). Die Details (Gewicht, Kategorie) zeigt der Hover.
		var lp := _c(l.pos)
		if l.get("wall", false) and target.has("fine"):
			_wandbild_zeichnen(Sim._v2i(l.pos))
		var hot: bool = Sim._v2i(l.pos) == _hover_cell
		var ico := _loot_icon(l.id)
		var isz := _cell * 1.15
		draw_circle(lp, isz * 0.62, Color(GOLD, 0.22 if not hot else 0.4))
		draw_arc(lp, isz * 0.62, 0, TAU, 28, GOLD, 2.0 if not hot else 3.0)
		if hot and ico != null:
			# Mit Maus: das Beutestück als Bild
			draw_texture_rect(ico, Rect2(lp - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false)
		else:
			# Ohne Maus: nur ein Markierungspunkt, das Bild bleibt dem Darüberfahren vorbehalten
			draw_circle(lp, _cell * 0.3, GOLD)
			draw_circle(lp, _cell * 0.3, Color(0.05, 0.06, 0.09), false, 1.5)
		# Wertangabe als kleines Schild unter dem Objekt: ohne Ermittlung 0 €, dann ungefähr, mit Informant genau
		var val := _wert_schild(int(l.value))
		var fs := maxi(10, int(_cell * 0.34))
		var vsz := font_for_label().get_string_size(val, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var vb := Rect2(lp + Vector2(-vsz.x * 0.5 - 4, isz * 0.62 + 2), Vector2(vsz.x + 8, fs + 6))
		draw_rect(vb, Color(0.05, 0.06, 0.09, 0.9))
		draw_rect(vb, GOLD, false, 1.0)
		draw_string(font_for_label(), vb.position + Vector2(4, fs + 1), val, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.97, 0.85, 0.55))
		_draw_lock_marker(Sim._v2i(l.pos))


## Geplante Wege je Person mit Haltepunkten.
func _zeichne_wege() -> void:
	# Geplante Wege je Person. Jede Person bekommt einen kleinen seitlichen Versatz, damit sich Wege an
	# Engstellen (Tür, Tresen) nicht überdecken. Haltepunkte und Objekt-Aktionen sind anklickbar (Hover).
	_waypoints.clear()
	var marken: Array = []  # gesammelt, damit übereinanderliegende Marken auffächern können
	var nteam := team.size()
	for ti in range(nteam):
		var c: Dictionary = team[ti]
		var col: Color = COLORS.get(c.id, Color.WHITE)
		var fade := 1.0 if (selected_id == "" or c.id == selected_id) else 0.22
		var shift := Vector2.ONE * (float(ti) - float(nteam - 1) * 0.5) * 0.16 * _cell if nteam > 1 else Vector2.ZERO
		var pos := _c(c.start) + shift
		var n := 1
		var actions: Array = plans.get(c.id, [])
		var pts: Array = []             # Haltepunkte (Index in _waypoints), für die Nummern
		var line: Array = [pos]         # Weg entlang der begehbaren Unterfelder
		var prev_f: Vector2i = Sim.center_i(Sim._v2i(c.start))
		for ai in range(actions.size()):
			var a: Dictionary = actions[ai]
			var goal := Vector2i(-1, -1)
			var obj_pos := Vector2(-1, -1)
			if a.t == "MOVE" and a.has("fine"):
				goal = Vector2i(int(a.fine[0]), int(a.fine[1]))
			elif a.t == "MOVE" and a.has("cell"):
				goal = Sim.center_i(Vector2i(int(a.cell[0]), int(a.cell[1])))
			elif a.t == "MOVE" and target.points.has(a.get("to", "")):
				goal = Sim.center_i(Sim._v2i(target.points[a.get("to", "")]))
			elif a.has("on") and target.points.has(a.get("on", "")):
				obj_pos = _c(target.points[a.on])
			elif a.has("loot"):
				for l in target.loot:
					if l.id == a.loot:
						obj_pos = _c(l.pos)
			if goal.x < 0:
				if obj_pos.x >= 0:
					_waypoints.append({"pos": obj_pos + shift, "action": a, "who": c.name, "color": col, "id": c.id, "i": ai})
				continue
			for f in Sim.plan_route(target, prev_f, goal):
				line.append(_fpos(f) + shift)
			if line.size() == 1:
				line.append(_fpos(goal) + shift)
			var gp := _fpos(goal) + shift
			prev_f = goal
			# Einsteigen bekommt keine Marke: dort enden alle Wege, und die Zeitleiste nennt die Ankunft am Wagen
			if a.get("board", false) or a.get("to", "") == "fluchtwagen":
				continue
			pts.append(_waypoints.size())
			_waypoints.append({"pos": gp, "action": a, "who": c.name, "color": col, "id": c.id, "i": ai})
		# Keine Laufwege mehr: nur die nummerierten Aktionsmarken. Die Marken der gewählten Person sind größer.
		var mr := _cell * (0.44 if c.id == selected_id else 0.36)
		for wp in pts:
			marken.append({"wp": wp, "n": n, "r": mr, "color": Color(col, fade), "fade": fade})
			n += 1
	_zeichne_marken(marken)


## Zeichnet die Haltepunkte; Marken an derselben Stelle stehen nebeneinander und bleiben lesbar und anklickbar.
func _zeichne_marken(marken: Array) -> void:
	var orte := faechere_auf(marken.map(func(m): return _waypoints[m.wp].pos), _cell * 0.8)
	for i in marken.size():
		var m: Dictionary = marken[i]
		var q: Vector2 = orte[i]
		_waypoints[m.wp].pos = q
		draw_circle(q + Vector2(1, 2), m.r, Color(0, 0, 0, 0.35 * m.fade))
		draw_circle(q, m.r, m.color)
		_text_center(q, str(m.n), Color(0.05, 0.05, 0.08), _cell * 0.4)


## Punkte, die näher als abstand beieinanderliegen, als Reihe mit diesem Abstand um ihre Mitte anordnen.
static func faechere_auf(punkte: Array, abstand: float) -> Array:
	var gruppen: Array = []
	for i in punkte.size():
		var passt := gruppen.filter(func(g): return g.any(func(j): return punkte[j].distance_to(punkte[i]) < abstand))
		var neu: Array = [i]
		for g in passt:
			neu = g + neu
			gruppen.erase(g)
		gruppen.append(neu)
	var out := punkte.duplicate()
	for g in gruppen:
		var mitte := Vector2.ZERO
		for j in g:
			mitte += punkte[j] / float(g.size())
		for k in g.size():
			if g.size() > 1:
				out[g[k]] = mitte + Vector2((k - (g.size() - 1) * 0.5) * abstand, 0)
	return out


## Der gewählte Schritt bekommt einen Ring.
func _zeichne_schritt_markierung() -> void:
	# Der gewählte Schritt (aus Zeitleiste oder Marke) bekommt einen Ring, auch wenn er ohne Zahl ist
	if not marked_step.is_empty():
		for w in _waypoints:
			if w.id == marked_step.id and int(w.i) == int(marked_step.i):
				draw_arc(w.pos, _cell * 0.5, 0, TAU, 24, Color(0.98, 0.85, 0.35), 3.0)


## Personen auf Startpositionen. Die gewählte Person kommt zuletzt.
func _zeichne_personen() -> void:
	# Personen auf Startpositionen. Die gewählte Person kommt zuletzt, damit sie auf einem gemeinsamen Feld vorne steht.
	var reihenfolge := range(team.size())
	reihenfolge.sort_custom(func(a, b): return team[a].id == selected_id and team[b].id != selected_id)
	for i in reihenfolge:
		var c: Dictionary = team[i]
		if not _frame.is_empty():
			break
		var pc := _c(c.start)
		if c.id == selected_id:
			draw_arc(pc, _cell * 0.6, 0, TAU, 24, Color(0.98, 0.85, 0.35), 3.0)
		_draw_sprite(pc, "crew_%s" % c.id, false, Vector2(0, 1))
		_number_badge(pc, i + 1, COLORS.get(c.id, Color.WHITE))

## Alarmanlage zeichnen: aktiv = Alarmzeichen an den Objekten, aus = keine Zeichen mehr.
## Beim Darüberfahren über das Panel: Verbindungen zu den Objekten (aktiv: durchgezogen, aus: gestrichelt).
func _draw_alarm() -> void:
	if not target.has("panel") or not "informant" in wissen:
		return
	var aus := alarm_aus()
	var pp := _c(target.panel.pos)
	var zellen := _gesicherte_zellen()
	var rot := Color(0.95, 0.35, 0.3)
	var grau := Color(0.55, 0.58, 0.65)
	if not aus:
		for z in zellen:
			var p: Vector2 = z.pos + Vector2(-_cell * 0.42, -_cell * 0.42)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -_cell * 0.16), p + Vector2(_cell * 0.14, _cell * 0.12), p + Vector2(-_cell * 0.14, _cell * 0.12)]), rot)
	if _hover_cell == Sim._v2i(target.panel.pos):
		for z in zellen:
			if aus:
				_dashed(pp, z.pos, grau, 1.5)
			else:
				draw_line(pp, z.pos, Color(rot, 0.85), 2.0)
				draw_circle(z.pos, _cell * 0.12, Color(rot, 0.9))
		if aus:
			_text_center(pp + Vector2(0, -_cell * 0.6), Texte.t("grid.alarm_aus"), grau, 12)
		else:
			_text_center(pp + Vector2(0, -_cell * 0.6), Texte.t("grid.alarm_aktiv"), rot, 12)

## Schlosszeichen rechts oben am Beutestück (SchlossZeichen: verschlossen, entriegelt, offen).
func _draw_lock_marker(cell: Vector2i) -> void:
	var zustand := SchlossZeichen.zustand_von(_obj_at(cell.x, cell.y))
	if zustand != "":
		SchlossZeichen.zeichne(self, _c(cell) + Vector2(_cell * 0.36, -_cell * 0.36), _cell * 0.2, zustand)

## Person im Grundriss. Läuft sie, wechseln die Beine und der Körper hebt sich leicht (Original: livDoAnims).
func _draw_walker(cp: Vector2, col: Color, initial: String, cdata: Array, key := "") -> void:
	var moving: bool = bool(cdata[3]) if cdata.size() > 3 else false
	if key != "":
		# Figur als Sprite wie in 3D, aber nur ein Feld hoch: bleibt im Grundriss und ragt nicht über die Wände
		var dir := Vector2(cdata[4], cdata[5]) if cdata.size() > 5 else Vector2(0, 1)
		var act := str(cdata[6]) if cdata.size() > 6 else ""
		var t := Time.get_ticks_msec() / 1000.0
		var n := dir.normalized() if dir.length() > 0.001 else Vector2(0, 1)
		var lift := 0.0
		if act == "TAKE":
			# Bücken und Aufnehmen: die Figur senkt sich kurz
			lift = absf(sin(t * 6.0)) * _cell * 0.12
		# Treppe: Figur wird unten ausgeblendet und oben eingeblendet (Mitte der Treppe ist unsichtbar)
		var alpha := 1.0
		if act == "TREPPE" and cdata.size() > 9:
			alpha = absf(2.0 * float(cdata[9]) - 1.0)
		_draw_sprite(cp + Vector2(0, lift), key, moving, dir, alpha)
		var hand := cp + n * _cell * 0.32 + Vector2(0, _cell * 0.1)
		if act == "TOOL":
			# Werkzeug am Schloss: Funken pulsieren an der Hand
			var pulse := 0.5 + 0.5 * sin(t * 14.0)
			draw_circle(hand, _cell * (0.12 + 0.08 * pulse), Color(1.0, 0.85, 0.3, 0.55 + 0.4 * pulse))
			draw_arc(hand, _cell * 0.22, 0, TAU, 12, Color(1.0, 0.85, 0.3, 0.8), 1.5)
		elif act == "OPEN" or act == "CLOSE":
			# Tür oder Vitrine geht auf: ein Bogen zeigt die Bewegung
			var a0 := n.angle() - 0.6 + 0.6 * sin(t * 4.0)
			draw_arc(cp + n * _cell * 0.4, _cell * 0.35, a0, a0 + 0.9, 10, Color(1.0, 0.85, 0.3, 0.9), 2.0)
		elif act == "TAKE":
			# Beute wird aufgenommen: ein goldener Punkt steigt über dem Kopf auf
			var up := fmod(t * 1.5, 1.0)
			draw_circle(cp + Vector2(0, -_cell * (0.6 + 0.3 * up)), _cell * 0.12, Color(0.98, 0.82, 0.25, 1.0 - up))
		return
	var phase := 0.0
	var bob := 0.0
	if moving:
		phase = fmod(float(_frame.get("t", 0.0)) * 6.0, TAU)
		bob = absf(sin(phase)) * _cell * 0.06
		var step := sin(phase) * _cell * 0.22
		draw_line(cp + Vector2(-_cell * 0.12, _cell * 0.34), cp + Vector2(-_cell * 0.12 + step, _cell * 0.6), Color(0.05, 0.07, 0.12), 3.0)
		draw_line(cp + Vector2(_cell * 0.12, _cell * 0.34), cp + Vector2(_cell * 0.12 - step, _cell * 0.6), Color(0.05, 0.07, 0.12), 3.0)
	var body := cp + Vector2(0, -bob)
	draw_circle(cp + Vector2(1, 2), _cell * 0.44, Color(0, 0, 0, 0.4))
	draw_circle(body, _cell * 0.44, Color(0.05, 0.07, 0.12))
	draw_circle(body, _cell * 0.38, col)
	_text_center(body, initial, Color(0.05, 0.05, 0.08), _cell * 0.42)

## Nummer einer Person über ihrer Figur. Die Zuordnung Nummer -> Name steht in der Legende.
func _number_badge(cp: Vector2, n: int, col: Color) -> void:
	var p := cp + Vector2(_cell * 0.42, -_cell * 0.95)
	draw_circle(p, _cell * 0.24, Color(0.05, 0.06, 0.1, 0.95))
	draw_arc(p, _cell * 0.24, 0, TAU, 16, col, 2.0)
	_text_center(p, str(n), Color(0.98, 0.96, 0.9), _cell * 0.3)

## Bild der Person für die Blickrichtung: acht Richtungen wie in 3D (figur_richtung.gd).
func _sprite(key: String, pose: String, dir: Vector2) -> Texture2D:
	var pfad := FigurRichtung.bild_pfad(key, pose, dir)
	if pfad == "":
		return null
	if not _sprite_cache.has(pfad):
		_sprite_cache[pfad] = load(pfad)
	return _sprite_cache[pfad]

func _draw_sprite(cp: Vector2, key: String, moving: bool, dir: Vector2, alpha := 1.0) -> void:
	var richtung := dir if dir.length() > 0.001 else Vector2(0, 1)
	var pose := "stehen"
	if moving:
		var t := float(_frame.get("t", 0.0))
		pose = FigurRichtung.pose_name(FigurRichtung.geh_pose(key, richtung, t * GEH_TEMPO_2D))
	var tex := _sprite(key, pose, richtung)
	if tex == null:
		return
	# Im Grundriss nur ein Feld hoch, damit die Figur im Feld bleibt (in 3D 1,8 m)
	var h := SPRITE_CELLS * _ch
	var w := h * float(tex.get_width()) / float(tex.get_height())
	var r := Rect2(cp.x - w * 0.5, cp.y + _ch * 0.4 - h, w, h)
	draw_texture_rect(tex, r, false, Color(1, 1, 1, alpha))
	if alpha < 0.05:
		return
	# Blickrichtung: kleines Dreieck am Fuß, zeigt wohin die Person schaut
	var d := dir.normalized() if dir.length() > 0.001 else Vector2(0, 1)
	var tip := cp + d * _cell * 0.62
	var side := Vector2(-d.y, d.x) * _cell * 0.16
	var base := cp + d * _cell * 0.38
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), Color(0.98, 0.9, 0.5, 0.95))

## Kleines Kürzel der Etage (EG, OG) unter jeder Person, damit man das Team auch dann sieht, wenn eine andere Etage gezeigt wird
func _draw_etage_kuerzel(cp: Vector2, cdata: Array, col: Color) -> void:
	var e := _etage_der_zeile(float(cdata[1]) / float(Sim.SUB))
	if e < 0:
		return
	_text_center(cp + Vector2(0, _cell * 0.95), str(target.floors[e].name), col, _cell * 0.32)


func _text_center(p: Vector2, txt: String, col: Color, fs: float) -> void:
	var size := ThemeDB.fallback_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs))
	draw_string(ThemeDB.fallback_font, p + Vector2(-size.x * 0.5, size.y * 0.3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), col)

func _dashed(a: Vector2, b: Vector2, col: Color, width := 2.0) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.5:
		return
	var dir := d / length
	var t := 0.0
	var dash := 5.0
	while t < length:
		var s := minf(t + dash, length)
		draw_line(a + dir * t, a + dir * s, col, width)
		t += dash * 2.0

func _draw_dynamic() -> void:
	var font := ThemeDB.fallback_font
	_zeichne_geraeusche()
	for g in target.guards:
		_zeichne_wache_sicht(g, font)
	_zeichne_dyn_personen()
	_draw_floors()
	_draw_dim_floors()
	_draw_treppen_hinweis()
	_zeichne_alarm_rahmen(font)

# Geräuschwellen: wachsende Ringe, die schnell verblassen
func _zeichne_geraeusche() -> void:
	var t: float = _frame.t
	for n in _noise:
		var age: float = t - float(n.t)
		if age < 0.0 or age > 2.5:
			continue
		var r := _cell * (0.6 + age * 3.0)
		var a := 0.5 * (1.0 - age / 2.5)
		draw_arc(_pos_of(n.x, n.y), r, 0, TAU, 40, Color(0.95, 0.95, 1.0, a), 2.0)

# Wache mit Sichtkegel, Verdachtsring und Namensschild
func _zeichne_wache_sicht(g: Dictionary, font: Font) -> void:
	var data: Array = _frame.guards.get(g.id, [])
	if data.is_empty() or data[2] == "IDLE" or not "nacht" in wissen:
		return
	var gp := _pos_of(data[0], data[1])
	var st: String = data[2]
	var col: Color = STATE_COL.get(st, Color.WHITE)
	var facing := Vector2(data[5], data[6]) if data.size() > 6 else Vector2(1, 0)
	var cone := _cone(Vector2(data[0], data[1]), facing, float(g.vision))
	draw_colored_polygon(cone, Color(col, 0.16))
	var outline := cone.duplicate()
	outline.append(cone[0])
	draw_polyline(outline, Color(col, 0.7), 1.5)
	var susp := clampf(float(data[3]) / 100.0, 0.0, 1.0)
	if susp > 0.0:
		draw_arc(gp, _cell * 0.62, -PI * 0.5, -PI * 0.5 + TAU * susp, 36, col, 3.0)
	draw_circle(gp + Vector2(1, 2), _cell * 0.4, Color(0, 0, 0, 0.35))
	draw_circle(gp, _cell * 0.4, Color(0.12, 0.12, 0.16))
	draw_arc(gp, _cell * 0.4, 0, TAU, 24, col, 2.0)
	draw_circle(gp, _cell * 0.2, col)
	var label: String = _state_label(st)
	var fs := maxi(9, int(_cell * 0.36))
	var sz := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_rect(Rect2(gp + Vector2(-sz.x * 0.5 - 3, _cell * 0.5), Vector2(sz.x + 6, fs + 4)), Color(0.05, 0.05, 0.08, 0.8))
	draw_string(font, gp + Vector2(-sz.x * 0.5, _cell * 0.5 + fs + 0.5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

# Personen: Sichtlinie zu den Wachen, die sie sehen, Farbring bei Entdeckung
func _zeichne_dyn_personen() -> void:
	for i in range(team.size()):
		var c: Dictionary = team[i]
		var cdata: Array = _frame.crew.get(c.id, [])
		# Wer eingestiegen ist, sitzt im Auto und ist im Grundriss nicht mehr zu sehen
		if cdata.is_empty() or (cdata.size() > 7 and bool(cdata[7])):
			continue
		var cp := _pos_of(cdata[0], cdata[1])
		var seen: bool = cdata[2]
		for g in target.guards:
			var gd: Array = _frame.guards.get(g.id, [])
			if gd.is_empty() or not gd[4] or gd[2] == "IDLE" or not "nacht" in wissen:
				continue
			_dashed(_pos_of(gd[0], gd[1]), cp, Color(1.0, 0.85, 0.2, 0.9), 1.5)
		var col2: Color = COLORS.get(c.id, Color.WHITE)
		if c.id == selected_id:
			draw_arc(cp, _cell * 0.6, 0, TAU, 24, Color(0.98, 0.85, 0.35), 3.0)
		if seen:
			draw_arc(cp, _cell * 0.66, 0, TAU, 24, Color(1.0, 0.3, 0.3), 2.5)
		_draw_walker(cp, col2, String(c.name).substr(0, 1), cdata, "crew_%s" % c.id)
		if cdata.size() > 8 and str(cdata[8]) != "":
			_text_center(cp + Vector2(0, -_cell * 1.3), Texte.t("sim.wartet_schild") % String(c.name).split(" ")[0], col2, _cell * 0.3)
		_number_badge(cp, i + 1, col2)
		_draw_etage_kuerzel(cp, cdata, col2)

# Alarmzustand: roter Rahmen und Countdown
func _zeichne_alarm_rahmen(font: Font) -> void:
	if not _frame.get("alarm", false):
		return
	var frame := Rect2(_origin, Vector2(String(target.map[0]).length() * _cw, target.map.size() * _ch))
	draw_rect(frame, Color(1.0, 0.25, 0.25, 0.7), false, 3.0)
	var cd: float = _frame.get("cd", -1.0)
	if cd >= 0.0:
		var txt := Texte.t("grid.polizei_in") % int(ceil(cd))
		draw_rect(Rect2(frame.position + Vector2(6, 6), Vector2(150, 22)), Color(0.35, 0.05, 0.05, 0.9))
		draw_string(font, frame.position + Vector2(12, 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.85, 0.8))

func _cone(origin: Vector2, facing: Vector2, vis: float) -> PackedVector2Array:
	## Sichtkegel in Blickrichtung. Jeder Strahl endet an der ersten Sperre,
	## so zeigt die Zeichnung denselben Bereich wie die Simulation.
	var pts := PackedVector2Array()
	pts.append(_pos_of(origin.x, origin.y))
	var dir0 := facing if facing.length() > 0.001 else Vector2(1, 0)
	var base := dir0.angle()
	var half := deg_to_rad(55.0)
	var n := 48
	for i in range(n + 1):
		var a := base - half + (2.0 * half) * float(i) / float(n)
		var dir := Vector2(cos(a), sin(a))
		var end := origin
		var d := 0.0
		while d <= vis:
			var p := origin + dir * d
			if _blocks(Vector2i(roundi(p.x), roundi(p.y))):
				break
			end = p
			d += 0.08
		pts.append(_pos_of(end.x, end.y))
	return pts
