class_name EditorEigenschaften
extends PanelContainer
## Das Feld „Eigenschaften“ rechts im Gebäude-Editor: oben der Wert für neu gesetzte Beute, darunter alles zum
## angeklickten Feld mit Bild, Wert und den passenden Aktionen. Es bleibt immer sichtbar, damit der Grundriss beim
## Anklicken nicht verrutscht.

## Eine Aktion zum angeklickten Feld wurde gewählt; nr ist die Stelle in der übergebenen Liste.
signal aktion_gewaehlt(nr: int)
## Der Wert des angeklickten Gegenstands wurde geändert.
signal wert_geaendert(neu: float)

const BREITE := 300.0
const BILD_HOEHE := 140.0

var wert: SpinBox  # Wert des angeklickten Gegenstands
var wert_neu: SpinBox  # Wert für die nächste gesetzte Beute
var titel: Label
var info: Label
var knoepfe: VBoxContainer
var neu_block: VBoxContainer
var wert_block: VBoxContainer
var _neu_titel: Label
var _bild: TextureRect


func _init() -> void:
	custom_minimum_size = Vector2(BREITE, 0)
	var rollen := ScrollContainer.new()
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rand := MarginContainer.new()
	for seite in ["left", "right", "top", "bottom"]:
		rand.add_theme_constant_override("margin_" + seite, 10)
	add_child(rand)
	rand.add_child(rollen)
	var spalte := VBoxContainer.new()
	spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spalte.add_theme_constant_override("separation", 8)
	rollen.add_child(spalte)
	var kopf := Label.new()
	kopf.text = Texte.t("editor.eigenschaften")
	kopf.add_theme_color_override("font_color", EditorPalette.RAHMEN)
	spalte.add_child(kopf)
	neu_block = VBoxContainer.new()
	neu_block.visible = false
	spalte.add_child(neu_block)
	_neu_titel = _zeile(neu_block)
	wert_neu = _wertfeld(neu_block, "editor.wert_neu", "editor.tipp_wert_neu")
	wert_neu.value = 1000
	neu_block.add_child(HSeparator.new())
	titel = _zeile(spalte)
	titel.add_theme_font_size_override("font_size", ThemeDB.fallback_font_size + 4)
	_bild = TextureRect.new()
	_bild.custom_minimum_size = Vector2(0, BILD_HOEHE)
	_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spalte.add_child(_bild)
	info = _zeile(spalte)
	wert_block = VBoxContainer.new()
	spalte.add_child(wert_block)
	wert = _wertfeld(wert_block, "editor.beute_wert_label", "editor.tipp_beute_wert")
	wert.value_changed.connect(func(neu: float) -> void: wert_geaendert.emit(neu))
	knoepfe = VBoxContainer.new()
	spalte.add_child(knoepfe)
	zeige_nichts()


## Ohne angeklicktes Feld steht hier, wie man an die Eigenschaften kommt.
func zeige_nichts() -> void:
	titel.text = Texte.t("editor.nichts_gewaehlt")
	info.text = Texte.t("editor.nichts_gewaehlt_hilfe")
	_bild.visible = false
	wert_block.visible = false
	_leere_knoepfe()


## euro ist der Wert des Gegenstands auf dem Feld, -1 ohne Wert. aktionen wie im Editor: {name, sperre, grund, hinweis}.
func zeige_feld(name: String, text: String, bild: String, euro: int, aktionen: Array) -> void:
	titel.text = name
	info.text = text
	_bild.texture = EditorBilder.zugeschnitten(bild)
	_bild.visible = _bild.texture != null
	wert_block.visible = euro >= 0
	if euro >= 0:
		wert.set_value_no_signal(euro)
	_leere_knoepfe()
	for nr in aktionen.size():
		_baue_knopf(aktionen[nr], nr)


## Der Block für neue Beute; ein leerer Name blendet ihn aus.
func zeige_neu(name: String) -> void:
	neu_block.visible = name != ""
	_neu_titel.text = Texte.t("editor.neue_beute") % name


## Übernimmt getippte Werte, die noch ohne Eingabetaste im Feld stehen.
func uebernimm() -> void:
	wert.apply()
	wert_neu.apply()


func _baue_knopf(a: Dictionary, nr: int) -> void:
	var knopf := UI.button(a.name, func() -> void: aktion_gewaehlt.emit(nr))
	knopf.focus_mode = Control.FOCUS_NONE
	knopf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	knopf.tooltip_text = a.hinweis
	knopf.disabled = a.sperre
	knoepfe.add_child(knopf)
	if a.sperre:  # warum es nicht geht, steht lesbar darunter und nicht nur im Tooltip
		_zeile(knoepfe).text = a.grund


func _leere_knoepfe() -> void:
	for alt in knoepfe.get_children():
		knoepfe.remove_child(alt)
		alt.queue_free()


static func _zeile(in_box: VBoxContainer) -> Label:
	var etikett := Label.new()
	etikett.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	in_box.add_child(etikett)
	return etikett


static func _wertfeld(in_box: VBoxContainer, etikett: String, tipp: String) -> SpinBox:
	_zeile(in_box).text = Texte.t(etikett)
	var feld := SpinBox.new()
	feld.max_value = 100000000
	feld.step = 1
	feld.custom_arrow_step = 100
	feld.suffix = "€"
	feld.tooltip_text = Texte.t(tipp)
	# Ein getippter Wert zählt auch ohne Eingabetaste, sobald man woanders hinklickt
	feld.get_line_edit().focus_exited.connect(feld.apply)
	in_box.add_child(feld)
	return feld
