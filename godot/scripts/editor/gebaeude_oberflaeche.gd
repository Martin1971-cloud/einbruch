class_name GebaeudeOberflaeche
extends RefCounted
## Die vier Flächen, die der Editor je Gebäude abfragt: Boden innen, Pflaster vor dem Haus (Vorplatz),
## Außenwand und Innenwand. Jede Fläche nimmt nur Kacheln einer bestimmten Art. Die Wahl steht als
## Angabe "oberflaeche" in der Gebäudedatei; eine fehlende Angabe gilt als Standard im Spiel.

const ROLLEN := ["boden", "vorplatz", "aussen", "wand"]
const VORPLATZ_PRAEFIX := "vorplatz_"


## Ob eine Kachel für diese Fläche passt. Der Vorplatz hat eigene Bodenkacheln mit dem Präfix.
static func passt(rolle: String, id: String, art: String) -> bool:
	match rolle:
		"boden":
			return art == "boden" and not id.begins_with(VORPLATZ_PRAEFIX)
		"vorplatz":
			return art == "boden" and id.begins_with(VORPLATZ_PRAEFIX)
		"aussen":
			return art == "aussen"
		"wand":
			return art == "wand"
	return false


## Alle Kacheln, die für diese Fläche in Frage kommen, alphabetisch.
static func auswahl(rolle: String) -> Array[String]:
	var ids: Array[String] = []
	for id in GameData.OBERFLAECHEN:
		if passt(rolle, id, GameData.OBERFLAECHEN[id].art):
			ids.append(id)
	ids.sort()
	return ids


## Setzt eine Fläche auf eine Kachel. Ein leerer Text entfernt die Angabe, dann gilt der Standard.
## Gibt einen Textschlüssel für den Fehler zurück, sonst "".
static func setze(d: Dictionary, rolle: String, id: String) -> String:
	if not ROLLEN.has(rolle):
		return "editor.flaeche_unbekannt"
	if id == "":
		if d.has("oberflaeche"):
			d.oberflaeche.erase(rolle)
		return ""
	if not auswahl(rolle).has(id):
		return "editor.flaeche_falsch"
	d.get_or_add("oberflaeche", {})[rolle] = id
	return ""
