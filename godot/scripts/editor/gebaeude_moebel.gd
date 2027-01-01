class_name GebaeudeMoebel
extends RefCounted
## Möbel im Gebäude-Editor. Ein Möbel belegt seine Grundfläche (GameData.MOEBEL_GROESSE). Jedes belegte Feld trägt
## das Zeichen, damit Laufwege und Sicht wie bisher über die Karte gehen. Die Liste "moebel" im Gebäude hält je Möbel
## Anker, Breite und Tiefe, damit das 3D-Modell einmal über die ganze Fläche steht.
## Alte Karten ohne Liste haben je Feld ein Möbel; das bleibt gültig.
## Vitrine (C), Theke (H), Kasse (K) und Tresor (S) sind Bedienstellen: je ein Feld, ohne Eintrag in der Liste und
## ohne Blickrichtung.

const CODES := ["R", "G", "P", "Z", "E", "U", "L", "M", "N", "V", "X", "Y", "A", "B"]
const BEDIENSTELLEN := ["C", "H", "K", "S"]
const FREI := "."
## Blickrichtungen eines Möbels in der Reihenfolge, in der "Möbel drehen" sie durchschaltet.
const BLICKE := ["sued", "ost", "nord", "west"]
## Richtung je Blick in Feldern: Süd zeigt nach unten (höhere Zeile), Ost nach rechts.
const RICHTUNG := {"sued": Vector2i(0, 1), "ost": Vector2i(1, 0), "nord": Vector2i(0, -1), "west": Vector2i(-1, 0)}


## Setzt ein Möbel mit Anker auf feld. "quer" dreht eine nicht quadratische Grundfläche um.
## Liefert "" bei Erfolg, sonst einen Textschlüssel. Alle belegten Felder müssen frei sein.
static func setze(daten: Dictionary, feld: Vector2i, code: String, quer := false) -> String:
	if not code in CODES + BEDIENSTELLEN:
		return "moebel.unbekannt"
	var groesse := groesse_von(code, quer)
	var flaeche := _flaeche(feld, groesse)
	for f in flaeche:
		# Die Kasse darf auch auf eine Theke
		if _zeichen(daten, f) != FREI and not (code == "K" and _zeichen(daten, f) == "H"):
			return "moebel.nicht_frei"
		if _beute_auf(daten, f):
			return "moebel.beute_dort"
		# Auf einem Zierstück steht kein Möbel; die Kasse darf auf ihren Tisch
		if code != "K" and GebaeudeDeko.steht_dort(daten, f):
			return "moebel.nicht_frei"
	for f in flaeche:
		_setze_zeichen(daten, f, code)
	if code in CODES:
		daten.get_or_add("moebel", []).append({"code": code, "pos": [feld.x, feld.y], "breite": groesse.x, "tiefe": groesse.y})
	return ""


## Was nach dem Entfernen bleibt: unter einer Kasse in oder an einer Theke die Theke, sonst Boden.
static func _darunter(daten: Dictionary, feld: Vector2i) -> String:
	if _zeichen(daten, feld) == "K":
		for richtung in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if _zeichen(daten, feld + richtung) == "H":
				return "H"
	return FREI


## Entfernt das Möbel, das auf feld steht, mit allen seinen Feldern. Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func entferne(daten: Dictionary, feld: Vector2i) -> String:
	var objekt := objekt_bei(daten, feld)
	var flaeche := [feld]
	if not objekt.is_empty():
		flaeche = belegt(objekt)
	elif not _zeichen(daten, feld) in CODES + BEDIENSTELLEN:
		return "moebel.kein_moebel"
	for f in flaeche:
		if _beute_auf(daten, f):
			return "moebel.beute_dort"
	for f in flaeche:
		_setze_zeichen(daten, f, _darunter(daten, f))
	if not objekt.is_empty():
		daten.moebel.erase(objekt)
	_loese_anhang(daten, feld)
	return ""


## Was nur zu der entfernten Bedienstelle gehörte: der Punkt des Tresors und die Zeichnung einer langen Vitrine.
static func _loese_anhang(daten: Dictionary, feld: Vector2i) -> void:
	if daten.get("points", {}).has("safe") and Sim._v2i(daten.points.safe) == feld:
		daten.points.erase("safe")
	if daten.has("vitrinen_lang"):
		var platz := Rect2(Vector2(feld) * Sim.SUB, Vector2.ONE * Sim.SUB)
		daten.vitrinen_lang = daten.vitrinen_lang.filter(func(r): return not Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]).intersects(platz))


## Das Möbel-Objekt aus der Liste, das feld belegt. Leer, wenn feld zu keinem Objekt gehört (auch bei Altbestand).
static func objekt_bei(daten: Dictionary, feld: Vector2i) -> Dictionary:
	for o in daten.get("moebel", []):
		if feld in belegt(o) and _zeichen(daten, feld) == o.code:
			return o
	return {}


## Dreht ein Möbel mit Grundfläche zur nächsten Blickrichtung. Ohne gespeicherte Richtung beginnt es mit Süd.
## Die Richtung steht im Objekt; ohne gespeicherte Richtung zeichnet das Spiel das Möbel nach den Wänden.
static func drehe(daten: Dictionary, feld: Vector2i) -> String:
	var objekt := objekt_bei(daten, feld)
	if objekt.is_empty():
		return "moebel.kein_objekt"
	var nr := BLICKE.find(objekt.get("blick", ""))
	objekt["blick"] = BLICKE[(nr + 1) % BLICKE.size()]
	return ""


## Anker eines Objekts: das Feld oben links, auf dem es gesetzt wurde.
static func anker(objekt: Dictionary) -> Vector2i:
	return Vector2i(int(objekt.pos[0]), int(objekt.pos[1]))


## Alle Felder, die ein Objekt aus der Liste belegt.
static func belegt(objekt: Dictionary) -> Array:
	return _flaeche(anker(objekt), Vector2i(int(objekt.breite), int(objekt.tiefe)))


## Grundfläche eines Möbelcodes, nach Drehung.
static func groesse_von(code: String, quer: bool) -> Vector2i:
	var g: Vector2i = GameData.MOEBEL_GROESSE.get(code, Vector2i.ONE)
	return Vector2i(g.y, g.x) if quer else g


## Ob der Code eine nicht quadratische Grundfläche hat, also zwei Drehungen im Editor bekommt.
static func dreibar(code: String) -> bool:
	var g := groesse_von(code, false)
	return g.x != g.y


static func _flaeche(anker_feld: Vector2i, groesse: Vector2i) -> Array:
	var out := []
	for y in groesse.y:
		for x in groesse.x:
			out.append(anker_feld + Vector2i(x, y))
	return out


static func _beute_auf(daten: Dictionary, feld: Vector2i) -> bool:
	for l in daten.get("loot", []):
		if Vector2i(int(l.pos[0]), int(l.pos[1])) == feld:
			return true
	return false


static func _zeichen(daten: Dictionary, feld: Vector2i) -> String:
	var zeile: String = daten.map[feld.y]
	return zeile[feld.x] if feld.x >= 0 and feld.x < zeile.length() and feld.y >= 0 and feld.y < daten.map.size() else ""


static func _setze_zeichen(daten: Dictionary, feld: Vector2i, zeichen: String) -> void:
	var zeile: String = daten.map[feld.y]
	daten.map[feld.y] = zeile.substr(0, feld.x) + zeichen + zeile.substr(feld.x + 1)
