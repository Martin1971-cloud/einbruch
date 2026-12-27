class_name SchlossZeichen
extends Control
## Vorhängeschloss als Zeichen für den Zustand eines Behälters, im Grundriss und in der Legende:
## rot mit geschlossenem Bügel = verschlossen, gelb mit angehobenem Bügel = entriegelt,
## grün mit zur Seite geschwenktem Bügel und Haken = offen.

const ZU := "zu"
const ENTRIEGELT := "entriegelt"
const OFFEN := "offen"
const FARBEN := {ZU: Color(0.9, 0.2, 0.2), ENTRIEGELT: Color(1.0, 0.82, 0.2), OFFEN: Color(0.35, 0.9, 0.45)}
const DUNKEL := Color(0.05, 0.06, 0.09)

var zustand := ZU


func _init(z := ZU) -> void:
	zustand = z
	custom_minimum_size = Vector2(16, 18)


func _draw() -> void:
	zeichne(self, size * 0.5, 6.0, zustand)


## Zustand aus den Angaben eines Behälters ("open", "locked"); leer, wenn es keine gibt.
static func zustand_von(st: Dictionary) -> String:
	if st.is_empty():
		return ""
	if bool(st.get("open", false)):
		return OFFEN
	return ZU if bool(st.get("locked", false)) else ENTRIEGELT


## Zeichnet das Schloss um p; s ist die halbe Breite etwa des Schlosskörpers.
static func zeichne(ci: CanvasItem, p: Vector2, s: float, z: String) -> void:
	var farbe: Color = FARBEN[z]
	var koerper := Rect2(p + Vector2(-0.85, -0.1) * s, Vector2(1.7, 1.3) * s)
	var buegel := _buegel(p, s, z)
	ci.draw_polyline(buegel, DUNKEL, s * 0.75)
	ci.draw_rect(koerper.grow(s * 0.2), DUNKEL)
	ci.draw_polyline(buegel, farbe, s * 0.38)
	ci.draw_rect(koerper, farbe)
	var mitte := koerper.get_center()
	if z == OFFEN:
		var haken := PackedVector2Array([mitte + Vector2(-0.5, 0.0) * s, mitte + Vector2(-0.1, 0.38) * s, mitte + Vector2(0.55, -0.38) * s])
		ci.draw_polyline(haken, DUNKEL, s * 0.3)
	else:
		ci.draw_circle(mitte, s * 0.26, DUNKEL)


## Linienzug des Bügels: beide Schenkel im Körper (zu), ein Schenkel frei (entriegelt), zur Seite geschwenkt (offen).
static func _buegel(p: Vector2, s: float, z: String) -> PackedVector2Array:
	var mitte := p + Vector2(0.0, -0.6) * s
	if z == ENTRIEGELT:
		mitte.y -= 0.45 * s
	elif z == OFFEN:
		mitte.x -= 1.1 * s
	var r := 0.55 * s
	var fest := 1.0 if z == OFFEN else -1.0  # Seite des Schenkels, der im Körper steckt
	var punkte := PackedVector2Array()
	for i in range(9):
		var w := PI + PI * i / 8.0
		punkte.append(mitte + Vector2(cos(w), sin(w)) * r)
	var unten := p.y
	var frei := unten if z == ZU else mitte.y + 0.15 * s
	punkte.insert(0, Vector2(mitte.x - r, unten if fest < 0.0 else frei))
	punkte.append(Vector2(mitte.x + r, unten if fest > 0.0 else frei))
	return punkte
