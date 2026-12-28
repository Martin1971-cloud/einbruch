class_name Register
extends VBoxContainer
## Karteikarten: oben eine Reihe Reiter, darunter die Seite der gewählten Karte.

signal gewaehlt(id: String)

const GOLD := Color(0.89, 0.71, 0.35)

var karten := {}  # Kennung -> Reiter
var kopf := HBoxContainer.new()
var aktiv := ""
var _seiten := {}


func _init() -> void:
	add_theme_constant_override("separation", 6)
	kopf.add_theme_constant_override("separation", 2)
	add_child(kopf)


## Neue Karte hinten anstellen. Die erste liegt vorn.
func add(id: String, titel: String, seite: Control) -> void:
	var b := _reiter(titel)
	b.pressed.connect(waehle.bind(id))
	kopf.add_child(b)
	karten[id] = b
	seite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(seite)
	_seiten[id] = seite
	seite.visible = false
	if aktiv == "":
		waehle(id)


func waehle(id: String) -> void:
	aktiv = id
	for k in karten:
		karten[k].set_pressed_no_signal(k == id)
		_seiten[k].visible = k == id
	gewaehlt.emit(id)


func _reiter(titel: String) -> Button:
	var b := Button.new()
	b.text = titel
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 13)
	var hinten := _form(Color(0.14, 0.16, 0.22))
	var vorn := _form(GOLD)
	for name in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(name, hinten)
	for name in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(name, vorn)
	for name in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(name, Color(0.07, 0.07, 0.1))
	return b


## Oben rund, unten gerade: wie der Reiter einer Karteikarte.
func _form(farbe: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.border_color = Color(GOLD, 0.4)
	sb.set_border_width_all(1)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.set_content_margin_all(6)
	return sb
