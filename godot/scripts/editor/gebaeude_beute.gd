class_name GebaeudeBeute
extends RefCounted
## Beute in der Gebäudedatei. Ein Eintrag liegt auf einem Feld. Ist "leer" gesetzt, hat das Objekt dort keine Beute.
## Name, Kategorie, Gewicht und Größe kommen aus GameData.ITEMS; Wert legt der Editor fest.

## Auf diesen Zeichen liegt keine Beute: außen, Wand, Tür und Fenster.
const OHNE_BEUTE := ["o", "W", "D", "F"]


static func eintrag_bei(d: Dictionary, feld: Vector2i) -> Dictionary:
	for l in d.get("loot", []):
		if Sim._v2i(l.pos) == feld:
			return l
	return {}


## Setzt eine Beuteart auf das Feld. Deko-Arten sind von Anfang an leer, alle anderen tragen Beute.
static func setze(d: Dictionary, feld: Vector2i, zeichen: String, item_id: String, wert: int) -> String:
	if zeichen == "" or zeichen in OHNE_BEUTE:
		return "editor.beute_feld"
	if not eintrag_bei(d, feld).is_empty():
		return "editor.beute_belegt"
	for l in d.get("loot", []):
		if l.id == item_id:
			return "editor.beute_doppelt"
	var item: Dictionary = GameData.ITEMS[item_id]
	var eintrag := {"id": item_id, "name": item.name, "kat": item.kat, "pos": [feld.x, feld.y], "value": wert, "weight": item.gewicht, "size": item.groesse}
	if item.kat == "deko":
		eintrag["leer"] = true
	d.get_or_add("loot", []).append(eintrag)
	return ""


static func entferne(d: Dictionary, feld: Vector2i) -> String:
	if eintrag_bei(d, feld).is_empty():
		return "editor.beute_keine"
	d["loot"] = d.loot.filter(func(l): return Sim._v2i(l.pos) != feld)
	return ""


## Schaltet "leer" um: leer heißt, das Objekt hat keine Beute.
static func leer_umschalten(d: Dictionary, feld: Vector2i) -> String:
	var eintrag := eintrag_bei(d, feld)
	if eintrag.is_empty():
		return "editor.beute_keine"
	if eintrag.get("leer", false):
		eintrag.erase("leer")
	else:
		eintrag["leer"] = true
	return ""
