class_name UI
extends RefCounted
## Kleine Helfer zum Bauen der Oberfläche im Code.


static func label(text: String, size := 16, color := Color(0.92, 0.9, 0.85), wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	return l


const PFEIL_FARBE := Color(1.0, 0.86, 0.15)  # leuchtendes Gelb, heller als die goldenen Überschriften
const PFEIL_PX := 18
const PFEIL_ECKEN := {
	"rechts": [Vector2(4, 2), Vector2(16, 9), Vector2(4, 16)],
	"links": [Vector2(14, 2), Vector2(2, 9), Vector2(14, 16)],
	"unten": [Vector2(2, 4), Vector2(16, 4), Vector2(9, 16)],
	"oben": [Vector2(2, 14), Vector2(16, 14), Vector2(9, 2)],
}
static var _pfeile := {}


## Gelber Pfeil zum Auf- und Zuklappen. Gezeichnet statt Schriftzeichen, damit er überall gleich groß ist.
static func pfeil(richtung: String) -> Texture2D:
	if not _pfeile.has(richtung):
		var bild := Image.create(PFEIL_PX, PFEIL_PX, false, Image.FORMAT_RGBA8)
		var ecken := PackedVector2Array(PFEIL_ECKEN[richtung])
		for y in PFEIL_PX:
			for x in PFEIL_PX:
				var treffer := 0  # vier Proben je Punkt glätten die schrägen Kanten
				for d in [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
					if Geometry2D.is_point_in_polygon(Vector2(x, y) + d, ecken):
						treffer += 1
				bild.set_pixel(x, y, Color(PFEIL_FARBE, treffer / 4.0))
		_pfeile[richtung] = ImageTexture.create_from_image(bild)
	return _pfeile[richtung]


## Symbol aus assets/icons (goldene Linien). Fehlt die Datei, bleibt es beim Text.
static func icon(name: String) -> Texture2D:
	var path := "res://assets/icons/%s.png" % name
	return load(path) if ResourceLoader.exists(path) else null


static func button(text: String, cb: Callable, min_w := 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 40)
	b.pressed.connect(cb)
	return b


static func background(color := Color(0.08, 0.09, 0.12)) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func margin(child: Control, px := 20) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", px)
	m.add_theme_constant_override("margin_right", px)
	m.add_theme_constant_override("margin_top", px)
	m.add_theme_constant_override("margin_bottom", px)
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(child)
	return m


static func card(content: Control) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.18)
	sb.border_color = Color(0.75, 0.6, 0.25, 0.5)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(content)
	return p


static func primary(text: String, cb: Callable, min_w := 0) -> Button:
	## Goldener Hauptknopf (z. B. „Ausführung vorbereiten“).
	var b := button(text, cb, min_w)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.89, 0.71, 0.35)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	var hover := sb.duplicate()
	hover.bg_color = Color(0.95, 0.78, 0.42)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", Color(0.07, 0.07, 0.1))
	b.add_theme_color_override("font_hover_color", Color(0.05, 0.05, 0.08))
	return b


## Zeigt an einem Knopf, dass sein Inhalt gerade gilt: gelb hinterlegt und fett.
static func markiere(b: Button, an: bool) -> void:
	var fett := FontVariation.new()
	fett.variation_embolden = 0.9
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.89, 0.71, 0.35)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	for name in ["normal", "hover", "pressed", "focus"]:
		if an:
			b.add_theme_stylebox_override(name, sb)
		else:
			b.remove_theme_stylebox_override(name)
	for name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		if an:
			b.add_theme_color_override(name, Color(0.07, 0.07, 0.1))
		else:
			b.remove_theme_color_override(name)
	if an:
		b.add_theme_font_override("font", fett)
	else:
		b.remove_theme_font_override("font")


static func backdrop(path := "res://assets/art/bg_default.jpg") -> TextureRect:
	## Nächtlicher Hintergrund aus assets/art (falls vorhanden), sonst radialer Verlauf.
	if ResourceLoader.exists(path):
		var pic := TextureRect.new()
		pic.texture = load(path)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return pic
	var grad := Gradient.new()
	grad.set_color(0, Color(0.13, 0.18, 0.3))
	grad.set_color(1, Color(0.02, 0.03, 0.06))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.45, 0.25)
	tex.fill_to = Vector2(1.0, 1.0)
	tex.width = 1024
	tex.height = 512
	var tr := TextureRect.new()
	tr.texture = tex
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Abgedunkelte Vollbildfläche mit einer Karte in der Mitte. Gibt die Box zurück, in die der Inhalt kommt.
static func karte_mitte(fenster: Control, breite: float, hoehe: float, abstand: int) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	fenster.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", card_style(Color(0.06, 0.08, 0.13, 0.98)))
	card.custom_minimum_size = Vector2(breite, hoehe)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	fenster.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", abstand)
	card.add_child(box)
	return box


static func card_style(color := Color(0.07, 0.1, 0.16, 0.72)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = Color(0.89, 0.71, 0.35, 0.4)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


## Einklappbarer Bereich (Drop-down): Kopfzeile mit ▸/▾ klappt den Inhalt auf oder zu.
static func fold(title: String, content: Control, open := true) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", card_style())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(kopf_knopf(title, content, open))
	v.add_child(content)
	return p


## Die Kopfzeile allein, für Leisten, die sie in ihre Zeile setzen: sie klappt content auf oder zu.
static func kopf_knopf(title: String, content: Control, open := true) -> Button:
	var head := Button.new()
	head.toggle_mode = true
	head.button_pressed = open
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.flat = true
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", Color(0.89, 0.71, 0.35))
	head.text = title.to_upper()
	head.icon = pfeil("unten" if open else "rechts")
	head.tooltip_text = Texte.t("ui.klick_aufklappen")
	content.visible = open
	head.toggled.connect(func(on: bool):
		content.visible = on
		head.icon = pfeil("unten" if on else "rechts"))
	return head


static var klapp_stand := {}  # Kennung -> aufgeklappt (oder vordere Karte); gilt, solange das Spiel läuft


## Die Kopfzeile eines Klappbereichs.
static func kopf_von(bereich: PanelContainer) -> Button:
	return bereich.get_child(0).get_child(0)


## Klappbereich, der sich merkt, ob der Spieler ihn auf- oder zugeklappt hat.
static func klappbar(id: String, title: String, content: Control, sonst_offen := true) -> PanelContainer:
	var p := fold(title, content, klapp_stand.get(id, sonst_offen))
	kopf_von(p).toggled.connect(func(an: bool) -> void: klapp_stand[id] = an)
	return p


## Ein Bereich, der den freien Platz füllt, gibt ihn zugeklappt an die anderen ab. huelle ist der Knoten, der den Platz
## belegt (der Bereich selbst oder sein Rahmen); aufgeklappt bekommt er seine bisherigen Größenangaben zurück.
## seitlich: eine Spalte neben anderen gibt auch ihre Breite ab. Erst aufrufen, wenn die Größen gesetzt sind.
static func weicht(bereich: PanelContainer, huelle: Control, seitlich := false) -> void:
	var offen_flags := huelle.size_flags_vertical
	var offen_breit := huelle.size_flags_horizontal
	var offen_mindest := huelle.custom_minimum_size
	var kopf := kopf_von(bereich)
	var setzen := func(auf: bool) -> void:
		huelle.size_flags_vertical = offen_flags if auf else Control.SIZE_SHRINK_BEGIN
		if seitlich:
			huelle.size_flags_horizontal = offen_breit if auf else Control.SIZE_SHRINK_BEGIN
			huelle.custom_minimum_size = offen_mindest if auf else Vector2.ZERO
		if huelle is ScrollContainer:  # ohne Rollen ist er so hoch wie sein Inhalt
			huelle.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if auf else ScrollContainer.SCROLL_MODE_DISABLED
	kopf.toggled.connect(setzen)
	setzen.call(kopf.button_pressed)


## Auswahlliste (Drop-down) für eine Einzelauswahl.
static func dropdown(items: Array, selected: int, cb: Callable) -> OptionButton:
	var ob := OptionButton.new()
	for i in range(items.size()):
		ob.add_item(str(items[i]), i)
	ob.select(selected)
	ob.item_selected.connect(func(i: int): cb.call(i))
	return ob


## Mehrfachauswahl als Menü mit Häkchen. items: [[Anzeige, Id], ...]. cb(id, an_oder_aus).
## Mehrfachauswahl als Knopf. Ohne Auswahl steht title dort, mit Auswahl steht auswahl dort (die Namen zeigt der Aufrufer daneben).
static func multi_menu(title: String, items: Array, selected: Array, cb: Callable, auswahl: String) -> MenuButton:
	var mb := MenuButton.new()
	mb.flat = false
	var pm := mb.get_popup()
	pm.hide_on_checkable_item_selection = false
	for i in range(items.size()):
		pm.add_check_item(str(items[i][0]), i)
		pm.set_item_checked(i, selected.has(items[i][1]))
	mb.clip_text = true
	mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var refresh := func():
		var names: Array = []
		for i in range(items.size()):
			if pm.is_item_checked(i):
				names.append(str(items[i][0]))
		# Kurze Anzeige, die Namen stehen im Hinweis
		mb.text = title if names.is_empty() else auswahl
		mb.tooltip_text = ", ".join(names) if not names.is_empty() else title
	refresh.call()
	pm.id_pressed.connect(func(i: int):
		var on := not pm.is_item_checked(i)
		pm.set_item_checked(i, on)
		cb.call(items[i][1], on)
		refresh.call())
	return mb

## Warnung, die man wegklicken muss: wenn etwas die nächste Aktion blockiert.
static func hinweis(host: Node, titel: String, text: String) -> void:
	var dlg := AcceptDialog.new()
	dlg.title = titel
	dlg.dialog_text = text
	dlg.ok_button_text = Texte.t("hint.verstanden")
	dlg.dialog_autowrap = true
	dlg.get_label().add_theme_font_size_override("font_size", 14)
	dialog_zeigen(host, dlg, 560)

## Modale Dialoge nacheinander: Godot erlaubt nur ein modales Fenster gleichzeitig, sonst meldet es einen Fehler.
## Der nächste Dialog erscheint, sobald der aktuelle geschlossen ist.
static var _warteschlange: Array = []
static var _offen: AcceptDialog = null

static func dialog_zeigen(host: Node, dlg: AcceptDialog, breite: int) -> void:
	_warteschlange.append([host, dlg, breite])
	if _offen == null or not is_instance_valid(_offen):
		_naechster_dialog()

static func _naechster_dialog() -> void:
	while not _warteschlange.is_empty():
		var eintrag: Array = _warteschlange.pop_front()
		var host: Node = eintrag[0]
		var dlg: AcceptDialog = eintrag[1]
		if not is_instance_valid(host) or not is_instance_valid(dlg):
			continue
		_offen = dlg
		host.add_child(dlg)
		dlg.confirmed.connect(_dialog_geschlossen.bind(dlg))
		dlg.canceled.connect(_dialog_geschlossen.bind(dlg))
		dlg.popup_centered(Vector2i(int(eintrag[2]), 0))
		return

## Beim Beenden: offene und wartende Dialoge freigeben, sonst bleiben sie als Speicherreste zurück.
static func dialoge_leeren() -> void:
	for eintrag in _warteschlange:
		(eintrag[1] as AcceptDialog).free()
	_warteschlange.clear()
	if _offen != null and is_instance_valid(_offen):
		if _offen.get_parent() != null:
			_offen.get_parent().remove_child(_offen)
		_offen.free()
	_offen = null

static func _dialog_geschlossen(dlg: AcceptDialog) -> void:
	dlg.queue_free()
	_offen = null
	_naechster_dialog()
