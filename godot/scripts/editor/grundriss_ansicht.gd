class_name GrundrissAnsicht
extends Control
## Grundriss im Editor: zeichnet die Felder einer Etage, meldet Klicks als Feldkoordinaten und zeigt das
## markierte Feld. Entscheiden tut der Editor.

signal feld_geklickt(feld: Vector2i)
## Rechtsklick: die Bildschirmposition öffnet das Aktionsmenü an der Maus.
signal feld_rechtsgeklickt(feld: Vector2i, bildschirm: Vector2i)
## Ziehen mit der linken Taste von einem Feld auf ein anderes: das Möbel oder der Gegenstand wird verschoben.
signal feld_verschoben(von: Vector2i, nach: Vector2i)

const FELD := 32.0
const OHNE_FELD := Vector2i(-1, -1)
const FARBEN := {
	"W": Color(0.2, 0.24, 0.34), "D": Color(0.48, 0.3, 0.16), "F": Color(0.55, 0.8, 0.95),
	".": Color(0.72, 0.6, 0.42), "o": Color(0.1, 0.12, 0.16),
}
const MOEBEL_FARBE := Color(0.42, 0.34, 0.26)
const AUSWAHL_FARBE := Color(1.0, 1.0, 1.0)
const PUNKT_FARBE := Color(0.95, 0.8, 0.2)
## Beute liegt im Grundriss als Marker auf ihrem Feld, auch auf einem Möbel. Das Zeichen des Feldes bleibt darunter sichtbar.
const BEUTE_FARBE := Color(0.85, 0.25, 0.85)
## Der Pfeil zeigt die Blickrichtung eines gedrehten Möbels. Weiß, damit er auf Holz und Mauer lesbar bleibt.
const PFEIL_FARBE := Color.WHITE
const PFEIL_RAND_FARBE := Color.BLACK

var zeilen: Array = []
var von := 0
var bis := 0
## Das markierte Feld.
var auswahl := OHNE_FELD
## Feld, auf dem die linke Taste gedrückt wurde. Leer, solange nichts gedrückt ist.
var _druck := OHNE_FELD
## Punkte des Gebäudes (Fluchtwagen, Eingang, ...): Kennung und Feld. Jeder Punkt erscheint als gelber Punkt ohne Buchstaben,
## damit er nicht mit den Kürzeln der Legende verwechselt wird. Der Name steht in der Infozeile.
var punkte := {}
var beute_felder: Array = []
## Möbel mit gespeicherter Blickrichtung (Einträge aus der Möbel-Liste des Gebäudes).
var blick_objekte: Array = []
## Beschreibung eines Feldes für den Tooltip, vom Editor gesetzt.
var beschreibe := Callable()


func _get_tooltip(at_position: Vector2) -> String:
	var feld := _feld_bei(at_position)
	if feld == OHNE_FELD or not beschreibe.is_valid():
		return ""
	return beschreibe.call(feld)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.button_index != MOUSE_BUTTON_LEFT and m.button_index != MOUSE_BUTTON_RIGHT:
			return
		if m.button_index == MOUSE_BUTTON_RIGHT:
			if m.pressed:
				feld_rechtsgeklickt.emit(_feld_bei(m.position), Vector2i(m.global_position))
		elif m.pressed:
			_druck = _feld_bei(m.position)
		else:
			_loslassen(_feld_bei(m.position))


func _feld_bei(p: Vector2) -> Vector2i:
	var feld := Vector2i(floori(p.x / FELD), floori(p.y / FELD) + von)
	if feld.y < von or feld.y >= bis:
		return OHNE_FELD
	return feld


## Loslassen der linken Taste: auf demselben Feld ist es ein Klick, auf einem anderen ein Verschieben.
## Außerhalb des Grundrisses geschieht nichts.
func _loslassen(nach: Vector2i) -> void:
	var von := _druck
	_druck = OHNE_FELD
	if von == OHNE_FELD or nach == OHNE_FELD:
		return
	if nach == von:
		feld_geklickt.emit(nach)
	else:
		feld_verschoben.emit(von, nach)


func _draw() -> void:
	var font := get_theme_default_font()
	for y in range(von, bis):
		var zeile: String = zeilen[y] if y < zeilen.size() else ""
		for x in range(zeile.length()):
			var c := zeile[x]
			var r := Rect2(x * FELD, (y - von) * FELD, FELD, FELD)
			draw_rect(r, FARBEN.get(c, MOEBEL_FARBE))
			if not FARBEN.has(c) and c != " ":
				draw_string(font, r.position + Vector2(9, 22), c, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	for y in range(bis - von + 1):
		draw_line(Vector2(0, y * FELD), Vector2(zeilen[0].length() * FELD if zeilen.size() > 0 else 0, y * FELD), Color(0, 0, 0, 0.15))
	if zeilen.size() > 0:
		for x in range(zeilen[0].length() + 1):
			draw_line(Vector2(x * FELD, 0), Vector2(x * FELD, (bis - von) * FELD), Color(0, 0, 0, 0.15))
	_rahmen(auswahl, AUSWAHL_FARBE, 2.0)
	for id in punkte:
		var feld := Sim._v2i(punkte[id])
		if feld.y < von or feld.y >= bis:
			continue
		var mitte := Vector2((feld.x + 0.5) * FELD, (feld.y - von + 0.5) * FELD)
		draw_circle(mitte, FELD * 0.3, PUNKT_FARBE)
	for feld in beute_felder:
		if feld.y < von or feld.y >= bis:
			continue
		var mitte := Vector2((feld.x + 0.5) * FELD, (feld.y - von + 0.5) * FELD)
		draw_circle(mitte, FELD * 0.2, BEUTE_FARBE)
		draw_arc(mitte, FELD * 0.2, 0.0, TAU, 16, Color.BLACK, 1.5)
	for objekt in blick_objekte:
		var pfeil := pfeil_punkte(objekt)
		if pfeil[0].y < von or pfeil[0].y >= bis:
			continue
		var start := (pfeil[0] - Vector2(0, von)) * FELD
		var spitze := (pfeil[1] - Vector2(0, von)) * FELD
		var richtung := (spitze - start).normalized()
		var seite := Vector2(-richtung.y, richtung.x) * 5.0
		var kopf := PackedVector2Array([spitze, spitze - richtung * 12.0 + seite * 1.4, spitze - richtung * 12.0 - seite * 1.4])
		# Dunkler Rand, damit der weiße Pfeil auch auf hellem Boden und Holz zu sehen ist.
		draw_line(start, spitze, PFEIL_RAND_FARBE, 7.0)
		draw_line(start, spitze, PFEIL_FARBE, 4.0)
		draw_colored_polygon(kopf, PFEIL_FARBE)
		draw_polyline(PackedVector2Array([kopf[0], kopf[1], kopf[2], kopf[0]]), PFEIL_RAND_FARBE, 2.0)


## Anfang und Spitze des Blickpfeils in Feldern, vom Mittelpunkt der Grundfläche aus. Die Länge folgt der kleineren Seite,
## damit der Pfeil auch bei einem schmalen Möbel innerhalb seiner Grundfläche bleibt.
static func pfeil_punkte(objekt: Dictionary) -> PackedVector2Array:
	var mitte := Vector2(objekt.pos[0], objekt.pos[1]) + Vector2(objekt.breite, objekt.tiefe) / 2.0
	var laenge := minf(objekt.breite, objekt.tiefe) * 0.45
	return PackedVector2Array([mitte, mitte + Vector2(GebaeudeMoebel.RICHTUNG[objekt.blick]) * laenge])


## Umrandet ein Feld, wenn es im sichtbaren Bereich liegt.
func _rahmen(feld: Vector2i, farbe: Color, breite: float) -> void:
	if feld == OHNE_FELD or feld.y < von or feld.y >= bis:
		return
	draw_rect(Rect2(feld.x * FELD, (feld.y - von) * FELD, FELD, FELD), farbe, false, breite)
