class_name FigurRichtung
## Blickrichtung einer Figur: Winkel auf acht Richtungen und Pfad des passenden Bildes.
## Eigene Datei, damit Tests die Zuordnung prüfen können, ohne die Anzeige-Szene zu laden.

## Acht Blickrichtungen, im Uhrzeigersinn ab rechts. Ein Bild pro Richtung heißt <figur>_<richtung>_<pose>.png.
const RICHTUNGEN_8 := ["rechts", "rechts_vorn", "vorn", "links_vorn", "links", "links_hinten", "hinten", "rechts_hinten"]

## Richtung aus dem Bewegungsvektor: Winkel in 45-Grad-Feldern, rechts = 0 Grad, vorn (zum Betrachter) = 90 Grad.
static func name(dir: Vector2) -> String:
	var winkel := rad_to_deg(atan2(dir.y, dir.x))
	var feld := posmod(int(floor((winkel + 22.5) / 45.0)), 8)
	return RICHTUNGEN_8[feld]

## Pfad des Bildes für acht Richtungen, oder "" wenn es das Bild nicht gibt (dann gilt die alte Vier-Richtungs-Anzeige).
static func bild_pfad(key: String, pose: String, dir: Vector2) -> String:
	var pfad := "res://assets/sprites/%s_%s_%s.png" % [key, name(dir), pose]
	return pfad if ResourceLoader.exists(pfad) else ""

## Name der Pose in den Bilddateien für acht Richtungen (stehen, gehen_1 bis gehen_4, arbeiten).
static func pose_name(pose: String) -> String:
	if pose == "idle":
		return "stehen"
	if pose == "arbeit":
		return "arbeiten"
	return "gehen_" + pose.trim_prefix("walk")

## Stehende Wache: sechs Sekunden Zyklus, drei Sekunden Normalhaltung, dann drei Sekunden Gürtel-Haltung.
static func wartepose(t: float) -> String:
	return "arbeit" if fmod(t, 6.0) >= 3.0 else "idle"
