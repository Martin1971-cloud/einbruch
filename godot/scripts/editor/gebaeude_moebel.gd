class_name GebaeudeMoebel
extends RefCounted
## Möbel im Gebäude-Editor: ein Möbelzeichen auf einem freien Feld, und sein Entfernen.
## Die Zeichen sind die Grundrisscodes, die das Spiel zeichnet. Ein Möbel ohne Beute ist frei setzbar.
## Vitrinen (C), Tresore (S), Kasse (K) und Theke (H) hängen an Beute oder der Kasse und sind hier nicht dabei.

const CODES := ["R", "G", "P", "Z", "E", "U", "L", "M", "N", "V", "X", "Y", "A"]
const FREI := "."


## Setzt ein Möbelzeichen auf ein freies Feld. Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func setze(daten: Dictionary, feld: Vector2i, code: String) -> String:
	if not code in CODES:
		return "moebel.unbekannt"
	if _zeichen(daten, feld) != FREI:
		return "moebel.nicht_frei"
	if _beute_auf(daten, feld):
		return "moebel.beute_dort"
	_setze_zeichen(daten, feld, code)
	return ""


## Entfernt ein Möbelzeichen. Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func entferne(daten: Dictionary, feld: Vector2i) -> String:
	if not _zeichen(daten, feld) in CODES:
		return "moebel.kein_moebel"
	if _beute_auf(daten, feld):
		return "moebel.beute_dort"
	_setze_zeichen(daten, feld, FREI)
	return ""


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
