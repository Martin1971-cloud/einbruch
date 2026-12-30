extends Control
## Die Vorgeschichte als Folge von Bildern mit je ein, zwei Sätzen (GameData.INTRO).
## Klick, Leertaste oder Enter blättern weiter, Esc überspringt. args.danach nennt das Ziel danach.

const ZOOM := 1.08      # so weit fährt die Kamera während eines Bildes heran
const ZOOM_S := 14.0
const BLENDE_S := 0.7
const SCHRIFT := 38     # der Text ist das Wichtigste neben dem Bild und auch vom Sofa aus lesbar

var main: Node
var args: Dictionary = {}
var seite := 0
var _buehne: Control
var _text: Label
var _zaehler: Label
var _weiter: Button
var _tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var grund := ColorRect.new()
	grund.color = Color(0.02, 0.02, 0.04)
	grund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(grund)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 18)
	var rand := UI.margin(spalte, 40)
	rand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(rand)
	_buehne = Control.new()
	_buehne.clip_contents = true
	_buehne.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_buehne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spalte.add_child(_buehne)
	_text = UI.label("", SCHRIFT, Color(0.95, 0.91, 0.82))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, SCHRIFT * 3)
	spalte.add_child(_text)
	spalte.add_child(_knopfzeile())
	grund.gui_input.connect(_klick)
	rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spalte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zeige()


func _knopfzeile() -> HBoxContainer:
	var zeile := HBoxContainer.new()
	zeile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zeile.add_child(UI.button(Texte.t("intro.ueberspringen"), ende, 200))
	_zaehler = UI.label("", 14, Color(0.6, 0.62, 0.7))
	_zaehler.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zaehler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(_zaehler)
	_weiter = UI.primary(Texte.t("intro.weiter"), weiter, 200)
	zeile.add_child(_weiter)
	return zeile


func weiter() -> void:
	if seite + 1 >= GameData.INTRO.size():
		ende()
		return
	seite += 1
	_zeige()


func ende() -> void:
	main.go(str(args.get("danach", "title")))


func _klick(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		weiter()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE:
		ende()
	elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		weiter()
	else:
		return
	get_viewport().set_input_as_handled()


func _zeige() -> void:
	var daten: Dictionary = GameData.INTRO[seite]
	for alt in _buehne.get_children():
		_buehne.remove_child(alt)
		alt.queue_free()
	var bild := _bild(daten)
	_buehne.add_child(bild)
	bild.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.text = Texte.t(daten.text)
	_zaehler.text = "%d / %d" % [seite + 1, GameData.INTRO.size()]
	_weiter.text = Texte.t("intro.beginnen" if seite + 1 == GameData.INTRO.size() else "intro.weiter")
	_fahrt(bild, daten.ganz)


func _bild(daten: Dictionary) -> TextureRect:
	var tafel := TextureRect.new()
	tafel.texture = load(daten.bild)
	tafel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tafel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if daten.ganz else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tafel


## Einblenden und langsam heranfahren, damit das Standbild lebt. Ein „ganzes“ Bild fährt nur bis zur vollen Größe,
## damit an seinen Rändern nichts abgeschnitten wird.
func _fahrt(bild: Control, ganz: bool) -> void:
	if _tween != null:
		_tween.kill()
	bild.modulate.a = 0.0
	var bis := 1.0 if ganz else ZOOM
	bild.scale = Vector2.ONE * (bis / ZOOM)
	bild.resized.connect(func() -> void: bild.pivot_offset = bild.size * 0.5)
	_tween = create_tween().set_parallel()
	_tween.tween_property(bild, "modulate:a", 1.0, BLENDE_S)
	_tween.tween_property(bild, "scale", Vector2.ONE * bis, ZOOM_S)
