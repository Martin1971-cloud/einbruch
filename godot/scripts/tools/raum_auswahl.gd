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


## Bild je Typ aus den Spielgrafiken (Vorschau im Editor). Fehlt ein Bild, bleibt die Vorschau leer.
const BILDER := {
	"R": "res://assets/objekte/einrichtung/regal.png",
	"G": "res://assets/objekte/einrichtung/moebel_neu/kommode_sued.png",
	"H": "res://assets/objekte/einrichtung/theke_draufsicht.png",
	"N": "res://assets/objekte/einrichtung/pflanze.png",
	"P": "res://assets/objekte/einrichtung/schreibtisch.png",
	"Z": "res://assets/objekte/einrichtung/zeitungsstaender.png",
	"C": "res://assets/objekte/einrichtung/vitrine_korpus.png",
	"S": "res://assets/objekte/einrichtung/safe_korpus.png",
	"K": "res://assets/objekte/einrichtung/kasse_aufsatz.png",
}


static func bild(code: String) -> Texture2D:
	return load(BILDER[code]) if BILDER.has(code) else null


static func fuer(ziel: String) -> Array:
	return PASSEND.get(ziel, ALLE)


static func groesse(code: String) -> Vector2i:
	return GROESSE.get(code, GROESSE_STANDARD)
