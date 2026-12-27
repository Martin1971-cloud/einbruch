class_name GrundrissAnsicht
extends Control
## Grundriss im Editor: zeichnet die Felder einer Etage, meldet Klicks als Feldkoordinaten und zeigt das
## markierte Feld. Entscheiden tut der Editor. Das Mausrad vergrößert, die mittlere Taste verschiebt den Ausschnitt.

signal feld_geklickt(feld: Vector2i)
## Rechtsklick: beendet im Editor das Setzen oder markiert das Feld.
signal feld_rechtsgeklickt(feld: Vector2i)
## Ziehen mit der linken Taste von einem Feld auf ein anderes: das Möbel oder der Gegenstand wird verschoben.
signal feld_verschoben(von: Vector2i, nach: Vector2i)
## Die Maus steht auf einem neuen Feld; gezogen_von ist das Feld, auf dem die linke Taste noch gedrückt ist.
signal feld_ueberfahren(feld: Vector2i, gezogen_von: Vector2i)
## Malen: ein Strich beginnt, läuft über Felder und endet beim Loslassen.
signal strich_begonnen
signal feld_gemalt(feld: Vector2i)
signal strich_beendet

const FELD := 32.0
const SCHIEBE_AB := 8.0  # ab so vielen Bildpunkten wird aus dem Klick ein Bewegen der Ansicht
const OHNE_FELD := Vector2i(-1, -1)
const ZOOM_MIN := 0.5
const ZOOM_MAX := 4.0
const ZOOM_SCHRITT := 1.15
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
const WAND_VERSATZ := 0.14  # so weit (in Feldern) rückt ein Gemälde zur Wand
var von := 0
var bis := 0
## Das markierte Feld.
var auswahl := OHNE_FELD
## Ob die linke Taste malt statt zu wählen und zu verschieben.
var malen := false
var zoom := 1.0
## Ob beim Ziehen und Loslassen die Umschalttaste gedrückt ist: dann wird nur die Beute gezogen, nicht das Möbel darunter.
var mit_umschalt := false
var _strich := OHNE_FELD  # zuletzt gemaltes Feld, solange ein Strich läuft
## Felder, deren Inhalt sich ziehen lässt: das vorher angeklickte Stück. Ziehen anderswo bewegt die Ansicht.
var greifbar: Array = []
var _druck_punkt := Vector2.ZERO
var _schiebt := false
## Feld, auf dem die linke Taste gedrückt wurde. Leer, solange nichts gedrückt ist.
var _druck := OHNE_FELD
var _schwebe := OHNE_FELD  # Feld unter dem Mauszeiger
## Vorschau am Mauszeiger aus EditorVorschau: {feld, groesse, farbe, bild}; leer ohne Vorschau.
var vorschau := {}
## Punkte des Gebäudes (Fluchtwagen, Eingang, ...): Kennung und Feld. Jeder Punkt erscheint als gelber Punkt ohne Buchstaben,
## damit er nicht mit den Kürzeln der Legende verwechselt wird. Der Name steht in der Infozeile.
var punkte := {}
var beute_felder: Array = []
## Möbel mit gespeicherter Blickrichtung (Einträge aus der Möbel-Liste des Gebäudes).
var blick_objekte: Array = []
## Möbel und Bedienstellen als Bild: {feld, groesse, bild}. Felder ohne Bild zeigen ihr Zeichen als Buchstaben.
var bilder: Array = []
## Beschreibung eines Feldes für den Tooltip, vom Editor gesetzt.
var beschreibe := Callable()


func _get_tooltip(at_position: Vector2) -> String:
	var feld := _feld_bei(at_position)
	if feld == OHNE_FELD or not beschreibe.is_valid():
		return ""
	return beschreibe.call(feld)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_taste(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		mit_umschalt = m.shift_pressed
		if m.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_verschiebe(m.relative)
		elif _strich != OHNE_FELD:
			_male_bis(_feld_bei(m.position))
		elif _druck != OHNE_FELD and not _druck in greifbar:
			_schiebt = _schiebt or m.position.distance_to(_druck_punkt) >= SCHIEBE_AB
			if _schiebt:
				_verschiebe(m.relative)
		_ueberfahre(_feld_bei(m.position))


func _notification(was: int) -> void:
	if was == NOTIFICATION_MOUSE_EXIT:
		_ueberfahre(OHNE_FELD)


func _ueberfahre(feld: Vector2i) -> void:
	if feld != _schwebe:
		_schwebe = feld
		feld_ueberfahren.emit(feld, _druck if _druck in greifbar else OHNE_FELD)


## Das Feld unter dem Mauszeiger.
func schwebt_ueber() -> Vector2i:
	return _schwebe


func _taste(m: InputEventMouseButton) -> void:
	match m.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if m.pressed:
				setze_zoom(zoom * (ZOOM_SCHRITT if m.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_SCHRITT), m.position / zoom)
			accept_event()  # sonst rollt der Rollbereich zugleich
		MOUSE_BUTTON_RIGHT:
			if m.pressed:
				feld_rechtsgeklickt.emit(_feld_bei(m.position))
		MOUSE_BUTTON_LEFT:
			if malen:
				_strich_taste(m)
			elif m.pressed:
				_druck = _feld_bei(m.position)
				_druck_punkt = m.position
				_schiebt = false
			elif _schiebt:
				_druck = OHNE_FELD
				_schiebt = false
			else:
				mit_umschalt = m.shift_pressed
				_loslassen(_feld_bei(m.position))


func _strich_taste(m: InputEventMouseButton) -> void:
	var feld := _feld_bei(m.position)
	mit_umschalt = m.shift_pressed
	if m.pressed and feld != OHNE_FELD:
		strich_begonnen.emit()
		_strich = feld
		feld_gemalt.emit(feld)
	elif not m.pressed and _strich != OHNE_FELD:
		_strich = OHNE_FELD
		strich_beendet.emit()


## Malt alle Felder zwischen dem letzten und dem neuen, damit eine schnelle Maus keine Lücken lässt.
func _male_bis(ziel: Vector2i) -> void:
	if ziel == OHNE_FELD or ziel == _strich:
		return
	var start := _strich
	var schritte := maxi(absi(ziel.x - start.x), absi(ziel.y - start.y))
	for i in range(1, schritte + 1):
		_strich = Vector2i(Vector2(start).lerp(Vector2(ziel), float(i) / schritte).round())
		feld_gemalt.emit(_strich)


## Größe des Grundrisses beim aktuellen Zoom.
func passe_groesse_an() -> void:
	var breite: int = zeilen[0].length() if zeilen.size() > 0 else 0
	custom_minimum_size = Vector2(breite, bis - von) * FELD * zoom if breite > 0 else Vector2.ZERO
	queue_redraw()


## Vergrößert oder verkleinert. punkt (in ungezoomten Maßen) bleibt dabei unter der Maus, soweit sich rollen lässt.
func setze_zoom(neu: float, punkt := Vector2.ZERO) -> void:
	var stelle := global_position + punkt * zoom
	zoom = clampf(neu, ZOOM_MIN, ZOOM_MAX)
	passe_groesse_an()
	if is_inside_tree() and punkt != Vector2.ZERO:
		await get_tree().process_frame  # erst dann kennt der Rollbereich die neue Größe
		_verschiebe(stelle - global_position - punkt * zoom)


## Rollt den Ausschnitt so, dass das Feld in der Mitte steht, soweit sich rollen lässt.
func zeige_feld(feld: Vector2i) -> void:
	var rollen := get_parent().get_parent() as ScrollContainer if get_parent() != null else null
	if rollen == null or not is_inside_tree():
		return
	await get_tree().process_frame  # nach einem Etagenwechsel kennt der Rollbereich erst dann die Größe
	var mitte := global_position + (Vector2(feld - Vector2i(0, von)) + Vector2(0.5, 0.5)) * FELD * zoom
	_verschiebe(rollen.get_global_rect().get_center() - mitte)


func _verschiebe(weg: Vector2) -> void:
	var rollen := get_parent().get_parent() as ScrollContainer if get_parent() != null else null
	if rollen != null:
		rollen.scroll_horizontal -= int(round(weg.x))
		rollen.scroll_vertical -= int(round(weg.y))


## Ob gerade mit gedrückter Taste gemalt wird.
func malt_gerade() -> bool:
	return _strich != OHNE_FELD


func _feld_bei(p: Vector2) -> Vector2i:
	# Die Maus meldet Punkte des vergrößerten Grundrisses, gezeichnet wird in Feldern der Grundgröße
	var feld := Vector2i(floori(p.x / zoom / FELD), floori(p.y / zoom / FELD) + von)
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
	elif von in greifbar:
		feld_verschoben.emit(von, nach)


func _draw() -> void:
	var font := get_theme_default_font()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(zoom, zoom))
	var mit_bild := _felder_mit_bild()
	for y in range(von, bis):
		var zeile: String = zeilen[y] if y < zeilen.size() else ""
		for x in range(zeile.length()):
			var c := zeile[x]
			var r := Rect2(x * FELD, (y - von) * FELD, FELD, FELD)
			draw_rect(r, FARBEN.get(c, MOEBEL_FARBE))
			if not FARBEN.has(c) and c != " " and not mit_bild.has(Vector2i(x, y)):
				draw_string(font, r.position + Vector2(9, 22), c, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	for y in range(bis - von + 1):
		draw_line(Vector2(0, y * FELD), Vector2(zeilen[0].length() * FELD if zeilen.size() > 0 else 0, y * FELD), Color(0, 0, 0, 0.15))
	if zeilen.size() > 0:
		for x in range(zeilen[0].length() + 1):
			draw_line(Vector2(x * FELD, 0), Vector2(x * FELD, (bis - von) * FELD), Color(0, 0, 0, 0.15))
	_zeichne_bilder()
	_rahmen(auswahl, AUSWAHL_FARBE, 2.0)
	_zeichne_vorschau()
	for id in punkte:
		var feld := Sim._v2i(punkte[id])
		if feld.y < von or feld.y >= bis:
			continue
		var mitte := Vector2((feld.x + 0.5) * FELD, (feld.y - von + 0.5) * FELD)
		draw_circle(mitte, FELD * 0.3, PUNKT_FARBE)
	for feld in beute_felder:
		if feld.y < von or feld.y >= bis:
			continue
		# Klein in der oberen rechten Ecke, damit das Bild darunter zu erkennen bleibt
		var mitte := Vector2((feld.x + 0.76) * FELD, (feld.y - von + 0.24) * FELD)
		draw_circle(mitte, FELD * 0.16, BEUTE_FARBE)
		draw_arc(mitte, FELD * 0.16, 0.0, TAU, 16, Color.BLACK, 1.5)
	var gemaelde: Array = bilder.filter(func(b): return b.get("wand", "") != "").map(func(b): return b.feld)
	for objekt in blick_objekte:
		if Vector2i(int(objekt.pos[0]), int(objekt.pos[1])) in gemaelde:
			continue  # bei Gemälden zeigt schon die Lage an der Wand die Richtung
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


func _felder_mit_bild() -> Dictionary:
	var out := {}
	for b in bilder:
		for y in b.groesse.y:
			for x in b.groesse.x:
				out[b.feld + Vector2i(x, y)] = true
	return out


## Jedes Bild füllt seine Grundfläche, ohne verzerrt zu werden.
func _zeichne_bilder() -> void:
	for b in bilder:
		if b.feld.y < von or b.feld.y >= bis:
			continue
		var platz := Rect2(Vector2(b.feld - Vector2i(0, von)) * FELD, Vector2(b.groesse) * FELD).grow(-1.0)
		var mass: Vector2 = b.bild.get_size()
		var faktor := minf(platz.size.x / mass.x, platz.size.y / mass.y)
		var mitte := platz.get_center()
		if b.get("wand", "") != "":  # Gemälde rücken an ihre Wand
			mitte -= Vector2(GebaeudeMoebel.RICHTUNG[b.wand]) * FELD * WAND_VERSATZ
		draw_texture_rect(b.bild, Rect2(mitte - mass * faktor / 2.0, mass * faktor), false)


## Das Stück halb durchsichtig auf seiner Grundfläche, darüber die Farbe: ob der Klick geht.
func _zeichne_vorschau() -> void:
	if vorschau.is_empty() or vorschau.farbe.a == 0.0:
		return
	var feld: Vector2i = vorschau.feld
	var platz := Rect2(Vector2(feld - Vector2i(0, von)) * FELD, Vector2(vorschau.groesse) * FELD)
	draw_rect(platz, Color(vorschau.farbe, 0.3))
	if vorschau.bild != null:
		var mass: Vector2 = vorschau.bild.get_size()
		var faktor := minf(platz.size.x / mass.x, platz.size.y / mass.y)
		draw_texture_rect(vorschau.bild, Rect2(platz.get_center() - mass * faktor / 2.0, mass * faktor), false, Color(1, 1, 1, 0.65))
	draw_rect(platz, vorschau.farbe, false, 2.0)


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
