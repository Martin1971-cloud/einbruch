class_name Schrittliste
extends VBoxContainer
## Die Schritte der gewählten Person: eine Zeile je Schritt, anklickbar, mit eigenem Rollbalken.
## Die Zeitleiste zeigt dieselben Schritte als Balken; den Wortlaut gibt es nur hier.

signal schritt_geklickt(index: int)
signal ab_hier_loeschen
signal dauer_geaendert(sekunden: float)

const FARBE := Color(0.9, 0.92, 0.96)
const FARBE_FEHLER := Color(1.0, 0.55, 0.5)

var knopf: Button  # „Ab hier löschen“: sichtbar, sobald ein Schritt gewählt ist
var dauer: SpinBox  # Sekunden eines gewählten Warte-Schritts; er darf auch mitten im Plan geändert werden
var _fuss: HBoxContainer
var _dauer_zeile: HBoxContainer
var _zeiten: Array = []  # je Zeile [von, bis] in Sekunden
var _laufend := -1       # Zeile, die an der Stelle der Zeitleiste gerade läuft
var eintraege: Array = []  # die Zeilen als Knöpfe, in der Reihenfolge der Schritte
var _titel: Label
var _zeilen: VBoxContainer
var _roller: ScrollContainer
var _stand := ""  # Titel und Zeilenzahl der letzten Anzeige: eine neue Zeile wird sichtbar gerollt


func _init() -> void:
	_titel = Label.new()
	_titel.add_theme_color_override("font_color", Color(0.89, 0.71, 0.35))
	_titel.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_titel)
	_roller = ScrollContainer.new()
	_roller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_roller)
	_zeilen = VBoxContainer.new()
	_zeilen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zeilen.add_theme_constant_override("separation", 0)
	_roller.add_child(_zeilen)
	_baue_fuss()


## Unter der Liste: was man mit dem gewählten Schritt tun kann.
func _baue_fuss() -> void:
	_fuss = HBoxContainer.new()
	_fuss.visible = false
	add_child(_fuss)
	_dauer_zeile = HBoxContainer.new()
	_dauer_zeile.add_child(UI.label(Texte.t("plan.wartezeit"), 13))
	dauer = SpinBox.new()
	dauer.min_value = 1
	dauer.max_value = 180
	dauer.suffix = "s"
	dauer.value_changed.connect(func(v: float) -> void: dauer_geaendert.emit(v))
	_dauer_zeile.add_child(dauer)
	_fuss.add_child(_dauer_zeile)
	var platz := Control.new()
	platz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fuss.add_child(platz)
	knopf = UI.button("", func() -> void: ab_hier_loeschen.emit(), 150)
	knopf.tooltip_text = Texte.t("plan.ab_hier_tip")
	_fuss.add_child(knopf)


## Zeigt die Fußzeile für den gewählten Schritt: wie viele Schritte ab ihm wegfallen und seine Wartezeit (-1: kein Warten).
func zeige_fuss(anzahl: int, sekunden: float) -> void:
	_fuss.visible = anzahl > 0
	knopf.text = Texte.t("plan.ab_hier") % anzahl
	_dauer_zeile.visible = sekunden >= 0.0
	if sekunden >= 0.0:
		dauer.set_value_no_signal(sekunden)


## Der Schritt, der zur Zeit t läuft, bekommt einen schmalen Strich. Die Hinterlegung bleibt der Auswahl vorbehalten.
func setze_zeit(t: float) -> void:
	var neu := -1
	for n in range(_zeiten.size()):
		if t >= _zeiten[n][0] and t < _zeiten[n][1]:
			neu = n
			break
	if neu == _laufend:
		return
	_strich(_laufend, false)
	_laufend = neu
	_strich(_laufend, true)


func laufende_zeile() -> int:
	return _laufend


func _strich(n: int, an: bool) -> void:
	if n < 0 or n >= eintraege.size():
		return
	var box: StyleBox = StyleBoxEmpty.new()
	if an:
		var linie := StyleBoxFlat.new()
		linie.bg_color = Color(0, 0, 0, 0)
		linie.border_color = Color(0.6, 0.85, 1.0)
		linie.border_width_left = 2
		box = linie
	box.set_content_margin_all(4)
	eintraege[n].add_theme_stylebox_override("normal", box)


## zeilen: Array aus {i, text, fehler, von, bis, aenderbar}; gewaehlt: Index des gewählten Schritts oder -1.
func zeige(titel: String, zeilen: Array, gewaehlt: int, schrift: int) -> void:
	_titel.text = titel
	for alt in _zeilen.get_children():
		_zeilen.remove_child(alt)
		alt.queue_free()
	var gewachsen := _stand.begins_with(titel + "/") and zeilen.size() > int(_stand.get_slice("/", 1))
	_stand = "%s/%d" % [titel, zeilen.size()]
	eintraege = []
	_fuss.visible = false
	_zeiten = zeilen.map(func(z: Dictionary) -> Array: return [float(z.von), float(z.bis)])
	_laufend = -1
	for z in zeilen:
		var b := _zeile(z, schrift)
		_zeilen.add_child(b)
		eintraege.append(b)
		if int(z.i) == gewaehlt:
			b.button_pressed = true
			_rolle_zu.call_deferred(b)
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
	if z.aenderbar:
		_kennzeichne(b, schrift)
	return b


## Ein Stift am Zeilenende: bei diesem Schritt lässt sich die Wartezeit ändern.
func _kennzeichne(b: Button, schrift: int) -> void:
	b.tooltip_text = Texte.t("plan.wartezeit_aenderbar")
	var stift := Label.new()
	stift.text = "✎"
	stift.add_theme_font_size_override("font_size", schrift + 3)
	stift.add_theme_color_override("font_color", Color(0.89, 0.71, 0.35))
	stift.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	stift.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stift.grow_vertical = Control.GROW_DIRECTION_BOTH
	b.add_child(stift)
