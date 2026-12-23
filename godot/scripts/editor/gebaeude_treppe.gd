class_name GebaeudeTreppe
extends RefCounted
## Treppen im Gebäude-Editor. Eine Treppe ist ein Paar Felder: eines auf dem EG, eines auf dem OG, an derselben Stelle.
## Die Stufen stehen als "T" in der Karte, das Paar steht in `treppen`. Das Spiel nutzt beides.

const ZEICHEN := "T"
const BEGEHBAR := [".", ZEICHEN]


## Verbindet zwei Felder auf verschiedenen Etagen. Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func verbinde(daten: Dictionary, a: Vector2i, b: Vector2i) -> String:
	var etage_a := _etage(daten, a.y)
	var etage_b := _etage(daten, b.y)
	if etage_a < 0 or etage_b < 0:
		return "treppe.ausserhalb"
	if etage_a == etage_b:
		return "treppe.gleiche_etage"
	if a.x != b.x:
		return "treppe.nicht_uebereinander"
	if _vergeben(daten, a) or _vergeben(daten, b):
		return "treppe.schon_verbunden"
	if not _begehbar(daten, a) or not _begehbar(daten, b):
		return "treppe.nicht_begehbar"
	var unten := a if etage_a < etage_b else b
	var oben := b if etage_a < etage_b else a
	_setze_zeichen(daten, a, ZEICHEN)
	_setze_zeichen(daten, b, ZEICHEN)
	if not daten.has("treppen"):
		daten["treppen"] = []
	daten.treppen.append([unten.x, unten.y, oben.x, oben.y])
	return ""


## Entfernt die Treppe, zu der das Feld gehört. Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func loesche(daten: Dictionary, feld: Vector2i) -> String:
	var treppen: Array = daten.get("treppen", [])
	for i in range(treppen.size()):
		var paar: Array = treppen[i]
		var a := Vector2i(int(paar[0]), int(paar[1]))
		var b := Vector2i(int(paar[2]), int(paar[3]))
		if feld == a or feld == b:
			treppen.remove_at(i)
			_setze_zeichen(daten, a, ".")
			_setze_zeichen(daten, b, ".")
			return ""
	return "treppe.keine_treppe"


static func _vergeben(daten: Dictionary, feld: Vector2i) -> bool:
	for paar in daten.get("treppen", []):
		if feld == Vector2i(int(paar[0]), int(paar[1])) or feld == Vector2i(int(paar[2]), int(paar[3])):
			return true
	return false


static func _begehbar(daten: Dictionary, feld: Vector2i) -> bool:
	var zeile: String = daten.map[feld.y]
	return feld.x >= 0 and feld.x < zeile.length() and zeile[feld.x] in BEGEHBAR


static func _setze_zeichen(daten: Dictionary, feld: Vector2i, zeichen: String) -> void:
	var zeile: String = daten.map[feld.y]
	daten.map[feld.y] = zeile.substr(0, feld.x) + zeichen + zeile.substr(feld.x + 1)


## Index der Etage zu einer Kartenzeile (-1, wenn keine passt).
static func _etage(daten: Dictionary, zeile: int) -> int:
	var etagen: Array = daten.get("floors", [])
	for i in range(etagen.size()):
		var rows: Array = etagen[i].rows
		if zeile >= int(rows[0]) and zeile < int(rows[1]):
			return i
	return -1
