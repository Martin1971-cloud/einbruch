class_name GebaeudeEingang
extends RefCounted
## Der Haupteingang: die Tür, durch die man von draußen hereinkommt (points.eingangstuer), und das Außenfeld
## davor (points.aussen_eingang). Von dort prüft die Regel A03, was draußen erreichbar ist.


static func ist_eingang(d: Dictionary, feld: Vector2i) -> bool:
	var punkte: Dictionary = d.get("points", {})
	return punkte.has("eingangstuer") and Sim._v2i(punkte.eingangstuer) == feld


## Macht die Tür zum Haupteingang. Dafür muss ein Außenfeld direkt an ihr liegen.
static func setze(d: Dictionary, feld: Vector2i) -> String:
	var aussen := _aussenfeld(d, feld)
	if aussen == Vector2i(-1, -1):
		return "editor.eingang_kein_aussen"
	var punkte: Dictionary = d.get_or_add("points", {})
	punkte["eingangstuer"] = [feld.x, feld.y]
	punkte["aussen_eingang"] = [aussen.x, aussen.y]
	return ""


static func aufheben(d: Dictionary) -> String:
	var punkte: Dictionary = d.get("points", {})
	punkte.erase("eingangstuer")
	punkte.erase("aussen_eingang")
	return ""


static func _aussenfeld(d: Dictionary, feld: Vector2i) -> Vector2i:
	for richtung in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var nachbar: Vector2i = feld + richtung
		if _zeichen(d, nachbar) == "o":
			return nachbar
	return Vector2i(-1, -1)


static func _zeichen(d: Dictionary, feld: Vector2i) -> String:
	var karte: Array = d.get("map", [])
	if feld.y < 0 or feld.y >= karte.size() or feld.x < 0 or feld.x >= String(karte[feld.y]).length():
		return ""
	return String(karte[feld.y][feld.x])
