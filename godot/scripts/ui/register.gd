class_name Register
extends VBoxContainer
## Karteikarten: oben die Reiter, darunter die Seite der gewählten Karte. Die Reiter stehen in einer Reihe oder wie in
## einem Karteikasten in zwei versetzten Reihen; jeder behält seinen Platz, der gewählte wird nur golden.

signal gewaehlt(id: String)

const GOLD := Color(0.89, 0.71, 0.35)
const UEBERDECKT := 6  # so weit steckt die hintere Reihe hinter der vorderen

var karten := {}  # Kennung -> Reiter
var kopf := HBoxContainer.new()
var aktiv := ""
var _seiten := {}
var _reihen := VBoxContainer.new()
var _vorn := HBoxContainer.new()
var _hinten: HBoxContainer  # nur im Karteikasten


func _init() -> void:
	add_theme_constant_override("separation", 6)
	kopf.add_theme_constant_override("separation", 2)
	add_child(kopf)
	_reihen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reihen.add_theme_constant_override("separation", -UEBERDECKT)
	kopf.add_child(_reihen)
	_vorn.add_theme_constant_override("separation", 2)
	_reihen.add_child(_vorn)


## Vor der ersten Karte aufrufen: eine zweite Reihe dahinter, um einen halben Reiter versetzt.
func zweireihig() -> void:
	var versatz := MarginContainer.new()
	versatz.add_theme_constant_override("margin_left", 18)
	versatz.add_theme_constant_override("margin_right", 6)
	_hinten = HBoxContainer.new()
	_hinten.add_theme_constant_override("separation", 3)
	versatz.add_child(_hinten)
	_reihen.add_child(versatz)
	_reihen.move_child(versatz, 0)  # zuerst gezeichnet, also hinter der vorderen Reihe


## Nach der letzten Karte: eine kürzere hintere Reihe füllt nur so viele Plätze wie ihre Reiter, nicht die ganze Breite.
func ausgleichen() -> void:
	if _hinten == null:
		return
	for i in range(_vorn.get_child_count() - _hinten.get_child_count()):
		var luecke := Control.new()
		luecke.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hinten.add_child(luecke)


## Neue Karte anstellen. Die erste ist zunächst gewählt. hinten: in die zweite Reihe des Karteikastens.
func add(id: String, titel: String, seite: Control, hinten := false) -> void:
	var b := _reiter(titel, hinten)
	b.pressed.connect(waehle.bind(id))
	(_hinten if hinten else _vorn).add_child(b)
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


func _reiter(titel: String, hinten: bool) -> Button:
	var b := Button.new()
	b.text = titel
	b.toggle_mode = true
	var flach := _hinten != null
	b.custom_minimum_size = Vector2(0, 27 if hinten else 25) if flach else Vector2(0, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 13)
	var ruhend := _form(Color(0.1, 0.12, 0.18) if hinten else Color(0.14, 0.16, 0.22), flach, hinten)
	var gewaehlt_form := _form(GOLD, flach, hinten)
	for name in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(name, ruhend)
	for name in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(name, gewaehlt_form)
	for name in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(name, Color(0.07, 0.07, 0.1))
	return b


## Oben rund, unten gerade: wie der Reiter einer Karteikarte.
func _form(farbe: Color, flach: bool, hinten: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.border_color = Color(GOLD, 0.4)
	sb.set_border_width_all(1)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.set_content_margin_all(6)
	if flach:
		sb.content_margin_top = 2
		sb.content_margin_bottom = UEBERDECKT if hinten else 2  # die Schrift bleibt über der vorderen Reihe
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 3
	return sb
