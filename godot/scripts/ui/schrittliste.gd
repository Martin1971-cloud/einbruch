class_name Schrittliste
extends PanelContainer
## Die Schritte der gewählten Person neben dem Grundriss: eine Zeile je Schritt, anklickbar, mit eigenem Rollbalken.
## Die Zeitleiste zeigt dieselben Schritte als Balken; den Wortlaut gibt es nur hier.

signal schritt_geklickt(index: int)
signal bearbeiten_gedrueckt

const BREITE := 390.0
const BREITE_ZU := 44.0
const FARBE := Color(0.9, 0.92, 0.96)
const FARBE_FEHLER := Color(1.0, 0.55, 0.5)

static var eingeklappt := false  # bleibt beim nächsten Planen so
var klapp_knopf: Button
var knopf: Button  # „Bearbeiten“: sichtbar, sobald ein Schritt gewählt ist
var eintraege: Array = []  # die Zeilen als Knöpfe, in der Reihenfolge der Schritte
var _titel: Label
var _gewaehlt := false  # ein Schritt ist gewählt: „Bearbeiten“ gehört dann zur offenen Liste
var _zeilen: VBoxContainer
var _roller: ScrollContainer
var _stand := ""  # Titel und Zeilenzahl der letzten Anzeige: eine neue Zeile wird sichtbar gerollt


func _init() -> void:
	custom_minimum_size = Vector2(BREITE, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", UI.card_style())
	var v := VBoxContainer.new()
	add_child(v)
	var kopf := HBoxContainer.new()
	v.add_child(kopf)
	klapp_knopf = UI.button("", func() -> void: klappe(not eingeklappt), 30)
	klapp_knopf.flat = true
	kopf.add_child(klapp_knopf)
	_titel = Label.new()
	_titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titel.add_theme_color_override("font_color", Color(0.89, 0.71, 0.35))
	_titel.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kopf.add_child(_titel)
	_roller = ScrollContainer.new()
	_roller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_roller)
	_zeilen = VBoxContainer.new()
	_zeilen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zeilen.add_theme_constant_override("separation", 0)
	_roller.add_child(_zeilen)
	knopf = UI.button(Texte.t("plan.bearbeiten"), func() -> void: bearbeiten_gedrueckt.emit(), 110)
	knopf.size_flags_horizontal = Control.SIZE_SHRINK_END
	knopf.visible = false
	v.add_child(knopf)
	klappe(eingeklappt)


## Zugeklappt bleibt nur der schmale Streifen mit dem Pfeil; der Grundriss bekommt den Platz.
func klappe(zu: bool) -> void:
	eingeklappt = zu
	custom_minimum_size = Vector2(BREITE_ZU if zu else BREITE, 0)
	klapp_knopf.icon = UI.pfeil("links" if zu else "rechts")
	klapp_knopf.tooltip_text = Texte.t("plan.liste_auf" if zu else "plan.liste_zu")
	_titel.visible = not zu
	_roller.visible = not zu
	knopf.visible = _gewaehlt and not zu


## zeilen: Array aus {i, text, fehler}; gewaehlt: Index des gewählten Schritts oder -1.
func zeige(titel: String, zeilen: Array, gewaehlt: int, schrift: int) -> void:
	_titel.text = titel
	for alt in _zeilen.get_children():
		_zeilen.remove_child(alt)
		alt.queue_free()
	var gewachsen := _stand.begins_with(titel + "/") and zeilen.size() > int(_stand.get_slice("/", 1))
	_stand = "%s/%d" % [titel, zeilen.size()]
	eintraege = []
	_gewaehlt = false
	for z in zeilen:
		var b := _zeile(z, schrift)
		_zeilen.add_child(b)
		eintraege.append(b)
		if int(z.i) == gewaehlt:
			b.button_pressed = true
			_gewaehlt = true
			_rolle_zu.call_deferred(b)
	knopf.visible = _gewaehlt and not eingeklappt
	if gewachsen and gewaehlt < 0:
		_rolle_zu.call_deferred(eintraege[-1])
	if zeilen.is_empty():
		var leer := Label.new()
		leer.text = Texte.t("plan.keine_aktionen")
		leer.add_theme_font_size_override("font_size", schrift)
		_zeilen.add_child(leer)


## Erst nach dem Aufbau rollen; bis dahin kann die Liste schon wieder neu aufgebaut sein.
func _rolle_zu(b: Control) -> void:
	if is_instance_valid(b) and _roller.is_ancestor_of(b):
		_roller.ensure_control_visible(b)


func _zeile(z: Dictionary, schrift: int) -> Button:
	var b := Button.new()
	b.text = z.text
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", schrift)
	var farbe: Color = FARBE_FEHLER if z.fehler else FARBE
	for name in ["font_color", "font_hover_color"]:
		b.add_theme_color_override(name, farbe)
	var marke := StyleBoxFlat.new()  # die gewählte Zeile ist hinterlegt
	marke.bg_color = Color(0.89, 0.71, 0.35, 0.22)
	marke.border_color = Color(0.89, 0.71, 0.35)
	marke.border_width_left = 3
	marke.set_content_margin_all(4)
	for name in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(name, marke)
	var leer := StyleBoxEmpty.new()  # sonst ohne Rahmen; „flat“ würde auch die Hinterlegung verstecken
	leer.set_content_margin_all(4)
	for name in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(name, leer)
	b.add_theme_color_override("font_pressed_color", farbe)
	b.add_theme_color_override("font_hover_pressed_color", farbe)
	var index := int(z.i)
	b.pressed.connect(func() -> void: schritt_geklickt.emit(index))
	return b
