class_name RaumLeinwand
extends Control
## Grundriss des Raumeditors: zeichnet Felder und alle Einrichtungsstücke, nimmt die Maus an. Ändert keine Daten
## selbst, sondern meldet Auswahl und Verschieben an den Editor (raum_editor.gd), der Rückgängig führt.

signal auswahl_gewaehlt(index: int)
signal verschoben(index: int, x0: int, y0: int)
signal verschieben_beendet

const RAND := 24.0  # Abstand des Grundrisses zum Rand in Pixeln
const HINTERGRUND := Color(0.07, 0.08, 0.11)
const FARBEN := {
	".": Color(0.86, 0.78, 0.62), "W": Color(0.2, 0.23, 0.31), "D": Color(0.55, 0.36, 0.2),
	"F": Color(0.55, 0.8, 0.98), "o": Color(0.35, 0.45, 0.32), "T": Color(0.6, 0.5, 0.4),
	"C": Color(0.4, 0.75, 0.9), "S": Color(0.6, 0.6, 0.65), "K": Color(0.95, 0.8, 0.35),
	"R": Color(0.45, 0.3, 0.18), "G": Color(0.5, 0.36, 0.22), "H": Color(0.4, 0.26, 0.14),
	"Z": Color(0.8, 0.75, 0.6), "P": Color(0.55, 0.42, 0.3), "N": Color(0.3, 0.55, 0.3),
}
const FARBE_SONST := Color(0.7, 0.4, 0.8)
const DEKO_FARBE := {
	"tisch": Color(0.55, 0.37, 0.2), "stuhl": Color(0.45, 0.27, 0.14), "pflanze": Color(0.2, 0.55, 0.25),
	"rundtisch": Color(0.55, 0.37, 0.2), "sessel": Color(0.45, 0.12, 0.14), "bild": Color(0.85, 0.7, 0.35),
	"regal": Color(0.4, 0.28, 0.16),
}
const FARBE_UNBEKANNT := Color(0.5, 0.5, 0.5)

var objekte: Array = []  # gehört dem Editor; hier nur gelesen
var auswahl := -1  # Index in objekte
var _grid: Dictionary = {}
var _tex: ImageTexture
var _ziehen := false
var _zieh_zeiger := Vector2.ZERO  # Zeiger beim Ziehen, in Unterfeldern
var _zieh_rect: Array = []  # Lage des gezogenen Stücks vor dem Ziehen


func _ready() -> void:
	resized.connect(_passe_breite)


## Die Leinwand ist genau so breit wie der Grundriss bei voller Höhe, damit die Seitenleiste direkt daneben steht.
func _passe_breite() -> void:
	if fh() == 0:
		return
	custom_minimum_size.x = fw() * (size.y - 2.0 * RAND) / fh() + 2.0 * RAND


## Grundriss und Einrichtung übernehmen.
func einrichten(grid: Dictionary, liste: Array) -> void:
	_grid = grid
	objekte = liste
	var bild := Image.create(int(grid.w), int(grid.h), false, Image.FORMAT_RGBA8)
	for y in range(int(grid.h)):
		for x in range(int(grid.w)):
			var zeichen := char((grid.zellen as PackedByteArray)[y * int(grid.w) + x])
			bild.set_pixel(x, y, FARBEN.get(zeichen, FARBE_SONST))
	_tex = ImageTexture.create_from_image(bild)
	_passe_breite()
	queue_redraw()


func fw() -> int:
	return int(_grid.w)


func fh() -> int:
	return int(_grid.h)


func _skala() -> float:
	return minf((size.x - 2.0 * RAND) / fw(), (size.y - 2.0 * RAND) / fh())


func _schirm(u: Vector2) -> Vector2:
	return Vector2(RAND, RAND) + u * _skala()


func _einheiten(p: Vector2) -> Vector2:
	return (p - Vector2(RAND, RAND)) / _skala()


func _rect_schirm(r: Array) -> Rect2:
	var a := _schirm(Vector2(r[0], r[1]))
	var b := _schirm(Vector2(r[2], r[3]))
	return Rect2(a, b - a)


## Oberstes anklickbares Stück am Bildschirmpunkt (Beute ist nicht anklickbar), -1 wenn keins.
func _objekt_bei(p: Vector2) -> int:
	var u := _einheiten(p)
	for i in range(objekte.size() - 1, -1, -1):
		var o: Dictionary = objekte[i]
		if o.art == "beute":
			continue
		var r: Array = o.rect
		if u.x >= r[0] and u.x < r[2] and u.y >= r[1] and u.y < r[3]:
			return i
	return -1


func _farbe(o: Dictionary) -> Color:
	if o.art == "moebel":
		return FARBEN.get(o.code, FARBE_SONST)
	return DEKO_FARBE.get(str(o.kind), FARBE_UNBEKANNT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), HINTERGRUND)
	if _tex == null:
		return
	draw_texture_rect(_tex, Rect2(Vector2(RAND, RAND), Vector2(fw(), fh()) * _skala()), false)
	# Verschobenes Möbel hinterlässt Boden an seiner alten Stelle; der Grundriss zeigt noch das alte Bild
	for o in objekte:
		if o.art == "moebel" and o.rect != o.orig:
			draw_rect(_rect_schirm(o.orig), FARBEN["."])
	var schrift := ThemeDB.fallback_font
	for i in range(objekte.size()):
		var o: Dictionary = objekte[i]
		if o.art == "beute":
			continue
		var rect := _rect_schirm(o.rect)
		if o.art == "moebel":
			draw_rect(rect.grow(-rect.size.x * 0.08), _farbe(o))
		else:
			draw_rect(rect.grow(-rect.size.x * 0.12), _farbe(o))
		if not RaumDaten.konflikte(_grid, objekte, i).is_empty():
			draw_rect(rect, Color(1.0, 0.2, 0.2), false, 2.0)
		if i == auswahl:
			draw_rect(rect.grow(3.0), Color(1.0, 1.0, 0.3), false, 2.0)
		draw_string(schrift, rect.position + Vector2(2, 11), str(o.kind), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var knopf := event as InputEventMouseButton
		if knopf.button_index != MOUSE_BUTTON_LEFT:
			return
		if knopf.pressed:
			_druecken(knopf.position)
		elif _ziehen:
			_ziehen = false
			verschieben_beendet.emit()
		accept_event()
	elif event is InputEventMouseMotion and _ziehen:
		_ziehe((event as InputEventMouseMotion).position)
		accept_event()


func _druecken(p: Vector2) -> void:
	var i := _objekt_bei(p)
	auswahl_gewaehlt.emit(i)
	if i < 0:
		return
	_ziehen = true
	_zieh_zeiger = _einheiten(p)
	_zieh_rect = (objekte[i].rect as Array).duplicate()


## Die Lage folgt dem Zeiger in Schritten des Rasters; der Editor entscheidet, ob sie gilt.
func _ziehe(p: Vector2) -> void:
	var o: Dictionary = objekte[auswahl]
	var d := _einheiten(p) - _zieh_zeiger
	var schritt := RaumDaten.schritt_fuer(o.kind)
	var dx := RaumDaten.einrasten(d.x, schritt)
	var dy := RaumDaten.einrasten(d.y, schritt)
	verschoben.emit(auswahl, _zieh_rect[0] + dx, _zieh_rect[1] + dy)
