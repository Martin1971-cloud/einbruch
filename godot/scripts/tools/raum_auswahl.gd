class_name RaumAuswahl
extends RefCounted
## Welche Möbel der Editor pro Gebäude zum Einfügen anbietet und wie groß sie dabei sind. Nur Typen, die das
## Spiel kennt (Grundrisszeichen wie in RaumDaten.MOEBEL_ARTEN).

const ALLE := ["R", "G", "H", "N", "P", "Z", "C", "S", "K"]
## Kiosk: Verkaufsraum mit Theke, Kasse, Zeitungen und Regalen, dazu Pflanzen. Kein Büro, keine Vitrinen.
## Kuriositäten-Laden: Vitrinen und Regale im Verkaufsraum, Kommode und Theke, hinten Büro und Safe.
const PASSEND := {
	"kiosk": ["H", "K", "R", "Z", "N"],
	"kuriositaet": ["C", "R", "G", "H", "K", "N", "P", "S"],
}
## Größe beim Einfügen in Feldern (Breite, Höhe). Kleine Stücke ein Feld, sonst zwei Felder nebeneinander.
const GROESSE := {"N": Vector2i(1, 1), "K": Vector2i(1, 1), "Z": Vector2i(1, 1), "S": Vector2i(1, 1)}
const GROESSE_STANDARD := Vector2i(2, 1)


static func fuer(ziel: String) -> Array:
	return PASSEND.get(ziel, ALLE)


static func groesse(code: String) -> Vector2i:
	return GROESSE.get(code, GROESSE_STANDARD)
