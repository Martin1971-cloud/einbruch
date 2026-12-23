class_name GebaeudeFenster
extends RefCounted
## Fenster im Gebäude-Editor. Jedes Fensterfeld hat einen Eintrag mit kind "glas" in der Türliste.
## Der Schalter "sicher" am Eintrag legt fest, ob das Glas einbruchssicher ist: true heißt Typ 2 (nicht
## einbrechbar, nicht mit einer Aktion belegbar), false oder fehlend heißt Typ 1 (einbrechbar).


## Der Fenstereintrag an diesem Feld, oder ein leeres Dictionary.
static func eintrag(daten: Dictionary, feld: Vector2i) -> Dictionary:
	for t in daten.get("doors", []):
		if t.get("kind", "") == "glas" and Vector2i(int(t.pos[0]), int(t.pos[1])) == feld:
			return t
	return {}


static func ist_sicher(daten: Dictionary, feld: Vector2i) -> bool:
	return bool(eintrag(daten, feld).get("sicher", false))


## Setzt den Schalter. Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func setze_sicher(daten: Dictionary, feld: Vector2i, sicher: bool) -> String:
	var e := eintrag(daten, feld)
	if e.is_empty():
		return "fenster.kein_fenster"
	e["sicher"] = sicher
	return ""
