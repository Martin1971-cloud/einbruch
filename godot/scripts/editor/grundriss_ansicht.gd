class_name GrundrissAnsicht
extends Control
## Grundriss im Editor: zeichnet die Felder einer Etage und meldet Klicks als Feldkoordinaten.
## Die Ansicht ändert nichts selbst; der Editor entscheidet, was ein Klick bewirkt.

signal feld_geklickt(feld: Vector2i, links: bool)

const FELD := 32.0
const FARBEN := {
	"W": Color(0.2, 0.24, 0.34), "D": Color(0.48, 0.3, 0.16), "F": Color(0.55, 0.8, 0.95),
	".": Color(0.72, 0.6, 0.42), "o": Color(0.1, 0.12, 0.16),
}
const MOEBEL_FARBE := Color(0.42, 0.34, 0.26)

var zeilen: Array = []
var von := 0
var bis := 0
var _zieht := false
var _links := true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.button_index != MOUSE_BUTTON_LEFT and m.button_index != MOUSE_BUTTON_RIGHT:
			return
		_zieht = m.pressed
		_links = m.button_index == MOUSE_BUTTON_LEFT
		if m.pressed:
			_klick(m.position)
	elif event is InputEventMouseMotion and _zieht:
		_klick((event as InputEventMouseMotion).position)


func _klick(p: Vector2) -> void:
	var feld := Vector2i(floori(p.x / FELD), floori(p.y / FELD) + von)
	if feld.y < von or feld.y >= bis:
		return
	feld_geklickt.emit(feld, _links)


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
