class_name GebaeudeGroesse
extends RefCounted
## Grundfläche eines Gebäudes ändern: Felder an den vier Rändern hinzufügen oder entfernen.
## Ein Wert gibt an, wie viele Felder an dieser Seite dazukommen (positiv) oder wegfallen (negativ).
## Alle Koordinaten wandern mit, damit Möbel, Türen, Punkte und Zeichnung zur Umgebung passen.
## Wegfallen darf nur, was leer ist. Sonst bleibt die Datei unverändert und der Grund wird zurückgegeben.

const UNTER_FELD := 16


## Liefert "" bei Erfolg, sonst einen Textschlüssel für den Grund. Bei Fehler ist `daten` unverändert.
static func aendere(daten: Dictionary, links: int, oben: int, rechts: int, unten: int) -> String:
	var karte: Array = daten.get("map", [])
	if karte.is_empty():
		return "groesse.keine_karte"
	var breite := String(karte[0]).length()
	var hoehe := karte.size()
	var neue_breite := breite + links + rechts
	var neue_hoehe := hoehe + oben + unten
	if neue_breite < 1 or neue_hoehe < 1:
		return "groesse.keine_flaeche"
	var fehler := _inhalt_im_randbereich(daten, links, oben, rechts, unten, breite, hoehe)
	if fehler != "":
		return fehler
	daten["map"] = _neue_karte(karte, links, oben, neue_breite, neue_hoehe)
	_verschiebe_felder(daten, links, oben)
	_verschiebe_etagen(daten.get("floors", []), oben, unten, neue_hoehe)
	var fine: Dictionary = daten.fine
	fine.w = float(neue_breite * UNTER_FELD)
	fine.h = float(neue_hoehe * UNTER_FELD)
	return ""


## Etagen liegen untereinander in der Karte. Die oberste Etage reicht bis zum neuen oberen Rand, die unterste bis zum
## neuen unteren Rand, damit die neuen Zeilen im Grundriss zu sehen sind. Die anderen Etagen wandern nur mit.
static func _verschiebe_etagen(etagen: Array, oben: int, unten: int, neue_hoehe: int) -> void:
	for nr in etagen.size():
		var etage: Dictionary = etagen[nr]
		var von := maxi(int(etage.rows[0]) + oben, 0)
		var bis := int(etage.rows[1]) + oben
		if nr == 0 and oben > 0:
			von = 0
		if nr == etagen.size() - 1:
			bis = neue_hoehe if unten > 0 else bis + unten
		etage.rows = [von, bis]


## Neue Karte: alte Zeichen an der Verschiebung, neue Ränder sind Außenfelder "o".
static func _neue_karte(karte: Array, links: int, oben: int, breite: int, hoehe: int) -> Array:
	var neu := []
	for ny in range(hoehe):
		var oy := ny - oben
		var zeile := ""
		for nx in range(breite):
			var ox := nx - links
			var alt: String = karte[oy] if oy >= 0 and oy < karte.size() else ""
			zeile += alt[ox] if ox >= 0 and ox < alt.length() else "o"
		neu.append(zeile)
	return neu


## Prüft, ob in den Feldern, die wegfallen, etwas liegt. Leere Ränder sind erlaubt.
static func _inhalt_im_randbereich(daten: Dictionary, links: int, oben: int, rechts: int, unten: int, breite: int, hoehe: int) -> String:
	var innen := Rect2i(maxi(-links, 0), maxi(-oben, 0), breite - maxi(-links, 0) - maxi(-rechts, 0), hoehe - maxi(-oben, 0) - maxi(-unten, 0))
	if innen.size.x < 1 or innen.size.y < 1:
		return "groesse.zu_viele"
	for p in _alle_feldpunkte(daten):
		if not innen.has_point(p):
			return "groesse.objekt_am_rand"
	for r in _alle_rechtecke(daten):
		if not innen.encloses(r):
			return "groesse.rechteck_am_rand"
	for y in range(hoehe):
		var zeile: String = daten.map[y]
		for x in range(breite):
			if not innen.has_point(Vector2i(x, y)) and zeile[x] != "o":
				return "groesse.wand_am_rand"
	return ""


## Alle Punkte in Feldkoordinaten.
static func _alle_feldpunkte(daten: Dictionary) -> Array:
	var punkte := []
	for t in daten.get("doors", []):
		punkte.append(_feld(t.pos))
	for l in daten.get("lichter", []):
		punkte.append(_feld(l.feld))
	for l in daten.get("loot", []):
		punkte.append(_feld(l.pos))
	for raum in daten.get("rooms", []):
		punkte.append(_feld(raum.pos))
	for s in daten.get("sensors", []):
		punkte.append(_feld(s.pos))
	for p in daten.get("scheinwerfer", []):
		punkte.append(_feld(p))
	if daten.has("sirene"):
		punkte.append(_feld(daten.sirene))
	for k in daten.get("points", {}):
		punkte.append(_feld(daten.points[k]))
	return punkte


## Alle Rechtecke in Feldkoordinaten (Unterfeld-Rechtecke werden umgerechnet).
static func _alle_rechtecke(daten: Dictionary) -> Array:
	var rechtecke := []
	for t in daten.get("treppen", []):
		rechtecke.append(_feld_rechteck(t))
	for r in daten.get("vorplatz_rechtecke", []):
		rechtecke.append(_feld_rechteck(r))
	for r in daten.get("vitrinen_lang", []):
		rechtecke.append(_unter_rechteck(r))
	for d in daten.get("deko", []):
		rechtecke.append(_unter_rechteck(d.rect))
	for r in daten.fine.paint:
		rechtecke.append(_unter_rechteck(r))
	return rechtecke


static func _verschiebe_felder(daten: Dictionary, dx: int, dy: int) -> void:
	for t in daten.get("doors", []):
		t.pos = _vers(t.pos, dx, dy, 1)
	for l in daten.get("lichter", []):
		l.feld = _vers(l.feld, dx, dy, 1)
	for l in daten.get("loot", []):
		l.pos = _vers(l.pos, dx, dy, 1)
	for raum in daten.get("rooms", []):
		raum.pos = _vers(raum.pos, dx, dy, 1)
	for s in daten.get("sensors", []):
		s.pos = _vers(s.pos, dx, dy, 1)
	if daten.has("scheinwerfer"):
		for i in range(daten.scheinwerfer.size()):
			daten.scheinwerfer[i] = _vers(daten.scheinwerfer[i], dx, dy, 1)
	if daten.has("sirene"):
		daten.sirene = _vers(daten.sirene, dx, dy, 1)
	for k in daten.get("points", {}):
		daten.points[k] = _vers(daten.points[k], dx, dy, 1)
	for i in range(daten.get("treppen", []).size()):
		daten.treppen[i] = _vers(daten.treppen[i], dx, dy, 1)
	for i in range(daten.get("vorplatz_rechtecke", []).size()):
		daten.vorplatz_rechtecke[i] = _vers(daten.vorplatz_rechtecke[i], dx, dy, 1)
	for i in range(daten.get("vitrinen_lang", []).size()):
		daten.vitrinen_lang[i] = _vers(daten.vitrinen_lang[i], dx, dy, UNTER_FELD)
	for d in daten.get("deko", []):
		d.rect = _vers(d.rect, dx, dy, UNTER_FELD)
	for r in daten.fine.paint:
		var neu := _vers(r.slice(0, 4), dx, dy, UNTER_FELD)
		r[0] = neu[0]
		r[1] = neu[1]
		r[2] = neu[2]
		r[3] = neu[3]


## Verschiebt [x, y] oder [x1, y1, x2, y2] um `dx`, `dy` in Einheiten von `skala` je Feld.
static func _vers(werte: Array, dx: int, dy: int, skala: int) -> Array:
	var neu := []
	for i in range(werte.size()):
		var versatz := dx if i % 2 == 0 else dy
		neu.append(werte[i] + versatz * skala)
	return neu


static func _feld(p) -> Vector2i:
	return Vector2i(int(p[0]), int(p[1]))


static func _feld_rechteck(r) -> Rect2i:
	return Rect2i(int(r[0]), int(r[1]), int(r[2]) - int(r[0]), int(r[3]) - int(r[1]))


static func _unter_rechteck(r) -> Rect2i:
	var x1 := int(floorf(float(r[0]) / UNTER_FELD))
	var y1 := int(floorf(float(r[1]) / UNTER_FELD))
	var x2 := int(ceilf(float(r[2]) / UNTER_FELD))
	var y2 := int(ceilf(float(r[3]) / UNTER_FELD))
	return Rect2i(x1, y1, x2 - x1, y2 - y1)
