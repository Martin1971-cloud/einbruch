class_name GebaeudeBeute
extends RefCounted
## Beute in der Gebäudedatei. Ein Eintrag liegt auf einem Feld. Ist "leer" gesetzt, ist der Gegenstand Deko: ohne Wert, nicht mitnehmbar.
## Name, Kategorie, Gewicht und Größe kommen aus GameData.ITEMS; Wert legt der Editor fest.

## Auf diesen Zeichen liegt keine Beute: außen, Wand, Tür und Fenster.
const OHNE_BEUTE := ["o", "W", "D", "F"]


## Blickrichtung eines Bildes auf feld: von der Wand in den Raum. Die hintere Wand (oben im Grundriss) hat Vorrang, weil man
## Bilder an den Seitenwänden in der Ausführung nur von der Kante sieht. Liegt die Wand links und rechts, zeigt es zur Raummitte.
## Ohne Wand am Feld ist das Ergebnis "" (kein Bild möglich).
static func wand_blick(d: Dictionary, feld: Vector2i) -> String:
	var karte: Array = d.get("map", [])
	var mitte := Vector2i(String(karte[0]).length() / 2, karte.size() / 2) if not karte.is_empty() else Vector2i.ZERO
	if _wand(karte, feld + Vector2i(0, -1)):
		return "sued"
	var links := _wand(karte, feld + Vector2i(-1, 0))
	var rechts := _wand(karte, feld + Vector2i(1, 0))
	if links or rechts:
		if links and rechts:
			return "ost" if mitte.x > feld.x else "west"
		return "ost" if links else "west"
	return "nord" if _wand(karte, feld + Vector2i(0, 1)) else ""


static func _wand(karte: Array, f: Vector2i) -> bool:
	return f.y >= 0 and f.y < karte.size() and f.x >= 0 and f.x < String(karte[f.y]).length() and String(karte[f.y]).substr(f.x, 1) == "W"


static func eintrag_bei(d: Dictionary, feld: Vector2i) -> Dictionary:
	for l in d.get("loot", []):
		if Sim._v2i(l.pos) == feld:
			return l
	return {}


## Setzt einen Gegenstand auf das Feld. Als Beute (deko false) hat er den Wert und ist mitnehmbar.
## Als Deko (deko true) hat er keinen Wert und ist nicht mitnehmbar; dann muss es ein Deko-Gegenstand sein.
static func setze(d: Dictionary, feld: Vector2i, zeichen: String, item_id: String, wert: int, deko: bool = false) -> String:
	if zeichen == "" or zeichen in OHNE_BEUTE:
		return "editor.beute_feld"
	if not eintrag_bei(d, feld).is_empty():
		return "editor.beute_belegt"
	for l in d.get("loot", []):
		if l.id == item_id:
			return "editor.beute_doppelt"
	var item: Dictionary = GameData.ITEMS[item_id]
	if deko and item.kat != "deko":
		return "editor.deko_nur_deko"
	if item.unter == "gemaelde" and wand_blick(d, feld) == "":
		return "editor.beute_nur_wand"
	if item.kat == "deko" and not zeichen in GameData.DEKO_AUF_KACHEL.get(item.unter, []):
		return "editor.deko_nicht_auf_kachel"
	var eintrag := {"id": item_id, "name": item.name, "kat": item.kat, "pos": [feld.x, feld.y], "value": wert, "weight": item.gewicht}
	# Gemälde hängen an der Wand: die 3D-Welt braucht das Kennzeichen, sonst wird es als Würfel gebaut
	if item.unter == "gemaelde":
		eintrag["wall"] = true
	if not deko and not d.get("bild_unter", {}).has(item_id):
		var platte := _platte_unter(d, feld)
		if platte != "":
			d.get_or_add("bild_unter", {})[item_id] = platte
	if deko:
		eintrag["leer"] = true
	d.get_or_add("loot", []).append(eintrag)
	return ""


## Möbeltyp mit Platte, der das Feld belegt. Leer, wenn auf dem Feld keine Platte liegt.
static func _platte_unter(d: Dictionary, feld: Vector2i) -> String:
	for o in d.get("moebel", []):
		if feld in GebaeudeMoebel.belegt(o):
			var typ: String = GameData.MOEBEL_TYP_FUER_CODE.get(o.code, "")
			if typ in GameData.PLATTEN_TYPEN:
				return typ
	return ""


static func entferne(d: Dictionary, feld: Vector2i) -> String:
	if eintrag_bei(d, feld).is_empty():
		return "editor.beute_keine"
	d["loot"] = d.loot.filter(func(l): return Sim._v2i(l.pos) != feld)
	return ""


## Ändert den Wert einer schon gesetzten Beute, ohne sie neu zu setzen.
static func setze_wert(d: Dictionary, feld: Vector2i, wert: int) -> String:
	var eintrag := eintrag_bei(d, feld)
	if eintrag.is_empty():
		return "editor.beute_keine"
	eintrag["value"] = wert
	return ""
