class_name GebaeudeFluchtwagen
extends RefCounted
## Der Fluchtwagen im Gebäude-Editor: ein Punkt im Freien, auf einem Außenfeld (Zeichen "o") des Grundrisses.


## Setzt den Fluchtwagen auf ein Außenfeld. Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func setze(daten: Dictionary, feld: Vector2i) -> String:
	var zeilen: Array = daten.get("map", [])
	if feld.y < 0 or feld.y >= zeilen.size():
		return "fluchtwagen.nicht_aussen"
	var zeile: String = zeilen[feld.y]
	if feld.x < 0 or feld.x >= zeile.length() or zeile[feld.x] != "o":
		return "fluchtwagen.nicht_aussen"
	daten["points"]["fluchtwagen"] = [feld.x, feld.y]
	return ""
