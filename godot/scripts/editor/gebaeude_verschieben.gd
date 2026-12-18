class_name GebaeudeVerschieben
extends RefCounted
## Verschiebt ein Möbel oder einen Beute-Gegenstand auf ein anderes Feld. Das Ziel wird mit denselben Befehlen geprüft
## wie beim Neusetzen: freie Grundfläche, Bilder nur an einer Wand, keine Beute auf dem Möbel. Ein Möbel behält seine
## Drehung und seine Blickrichtung. Die Regelhinweise kommt vom Editor, der diese Funktion als Aktion ausführt.


## Ob auf dem Feld etwas liegt, das sich verschieben lässt: ein Möbel mit Liste oder ein Beute-Gegenstand.
static func ist_verschiebbar(d: Dictionary, feld: Vector2i) -> bool:
	return not GebaeudeMoebel.objekt_bei(d, feld).is_empty() or not GebaeudeBeute.eintrag_bei(d, feld).is_empty()


## Verschiebt in der Kopie d. Liefert "" bei Erfolg, sonst einen Textschlüssel. Bei einem Fehler ist d zu verwerfen.
static func verschiebe(d: Dictionary, von: Vector2i, nach: Vector2i) -> String:
	var moebel := GebaeudeMoebel.objekt_bei(d, von)
	if not moebel.is_empty():
		return _moebel(d, moebel, nach)
	var beute := GebaeudeBeute.eintrag_bei(d, von)
	if beute.is_empty():
		return "editor.verschieben_nichts"
	var fehler := GebaeudeBeute.entferne(d, von)
	if fehler != "":
		return fehler
	var zeichen := String(d.map[nach.y]).substr(nach.x, 1) if nach.y >= 0 and nach.y < d.map.size() else ""
	fehler = GebaeudeBeute.setze(d, nach, zeichen, beute.id, int(beute.value))
	if fehler != "":
		return fehler
	# Setzen legt "leer" nur für Dekoration an; den alten Zustand übernehmen wir, damit er nicht verloren geht.
	if bool(beute.get("leer", false)) != bool(GebaeudeBeute.eintrag_bei(d, nach).get("leer", false)):
		return GebaeudeBeute.leer_umschalten(d, nach)
	return ""


static func _moebel(d: Dictionary, moebel: Dictionary, nach: Vector2i) -> String:
	var code: String = moebel.code
	var quer := int(moebel.breite) != GebaeudeMoebel.groesse_von(code, false).x
	var fehler := GebaeudeMoebel.entferne(d, GebaeudeMoebel.anker(moebel))
	if fehler != "":
		return fehler
	fehler = GebaeudeMoebel.setze(d, nach, code, quer)
	if fehler != "":
		return fehler
	if moebel.has("blick"):
		GebaeudeMoebel.objekt_bei(d, nach)["blick"] = moebel.blick
	return ""
