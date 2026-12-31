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

## Name der Pose in den Bilddateien für acht Richtungen (stehen, gehen_1 und folgende, arbeiten).
static func pose_name(pose: String) -> String:
	if pose == "idle":
		return "stehen"
	if pose == "arbeit":
		return "arbeiten"
	return "gehen_" + pose.trim_prefix("walk")

## Gehbilder je Doppelschritt, wenn eine Figur keine acht Richtungen hat (Pixelfiguren).
const GEHBILDER_EINFACH := 4

static var _gehbilder := {}

## So viele Gehbilder je Doppelschritt hat die Figur in dieser Richtung: gezählt an den Dateien.
static func gehbilder(key: String, dir: Vector2) -> int:
	var wer := "%s_%s" % [key, name(dir)]
	if not _gehbilder.has(wer):
		var n := 0
		while bild_pfad(key, pose_name("walk%d" % (n + 1)), dir) != "":
			n += 1
		_gehbilder[wer] = n if n > 0 else GEHBILDER_EINFACH
	return _gehbilder[wer]

## Gehstellung nach der Zahl der gegangenen Doppelschritte (auch Bruchteile): "walk1", "walk2", ...
static func geh_pose(key: String, dir: Vector2, doppelschritte: float) -> String:
	var n := gehbilder(key, dir)
	return "walk%d" % (posmod(int(floor(doppelschritte * n)), n) + 1)

## Stehende Wache: sechs Sekunden Zyklus, drei Sekunden Normalhaltung, dann drei Sekunden Gürtel-Haltung.
static func wartepose(t: float) -> String:
	return "arbeit" if fmod(t, 6.0) >= 3.0 else "idle"
