class_name GebaeudeMoebel
extends RefCounted
## Möbel im Gebäude-Editor. Ein Möbel belegt seine Grundfläche (GameData.MOEBEL_GROESSE). Jedes belegte Feld trägt
## das Zeichen, damit Laufwege und Sicht wie bisher über die Karte gehen. Die Liste "moebel" im Gebäude hält je Möbel
## Anker, Breite und Tiefe, damit das 3D-Modell einmal über die ganze Fläche steht.
## Alte Karten ohne Liste haben je Feld ein Möbel; das bleibt gültig.
## Vitrinen (C), Tresore (S), Kasse (K) und Theke (H) hängen an Beute oder der Kasse und sind hier nicht dabei.

const CODES := ["R", "G", "P", "Z", "E", "U", "L", "M", "N", "V", "X", "Y", "A", "B"]
const FREI := "."
## Blickrichtungen eines Möbels in der Reihenfolge, in der "Möbel drehen" sie durchschaltet.
const BLICKE := ["sued", "ost", "nord", "west"]
## Richtung je Blick in Feldern: Süd zeigt nach unten (höhere Zeile), Ost nach rechts.
const RICHTUNG := {"sued": Vector2i(0, 1), "ost": Vector2i(1, 0), "nord": Vector2i(0, -1), "west": Vector2i(-1, 0)}


## Setzt ein Möbel mit Anker auf feld. "quer" dreht eine nicht quadratische Grundfläche um.
## Liefert "" bei Erfolg, sonst einen Textschlüssel. Alle belegten Felder müssen frei sein.
static func setze(daten: Dictionary, feld: Vector2i, code: String, quer := false) -> String:
	if not code in CODES:
		return "moebel.unbekannt"
	var groesse := groesse_von(code, quer)
	var flaeche := _flaeche(feld, groesse)
	for f in flaeche:
		if _zeichen(daten, f) != FREI:
			return "moebel.nicht_frei"
		if _beute_auf(daten, f):
			return "moebel.beute_dort"
	for f in flaeche:
		_setze_zeichen(daten, f, code)
	daten.get_or_add("moebel", []).append({"code": code, "pos": [feld.x, feld.y], "breite": groesse.x, "tiefe": groesse.y})
	return ""


## Entfernt das Möbel, das auf feld steht, mit allen seinen Feldern. Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func entferne(daten: Dictionary, feld: Vector2i) -> String:
	var objekt := objekt_bei(daten, feld)
	var flaeche := [feld]
	if not objekt.is_empty():
		flaeche = belegt(objekt)
	elif not _zeichen(daten, feld) in CODES:
		return "moebel.kein_moebel"
	for f in flaeche:
		if _beute_auf(daten, f):
			return "moebel.beute_dort"
	for f in flaeche:
		_setze_zeichen(daten, f, FREI)
	if not objekt.is_empty():
		daten.moebel.erase(objekt)
	return ""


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
	var g: Vector2i = GameData.MOEBEL_GROESSE[code]
	return Vector2i(g.y, g.x) if quer else g


## Ob der Code eine nicht quadratische Grundfläche hat, also zwei Drehungen im Editor bekommt.
static func dreibar(code: String) -> bool:
	var g: Vector2i = GameData.MOEBEL_GROESSE[code]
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
