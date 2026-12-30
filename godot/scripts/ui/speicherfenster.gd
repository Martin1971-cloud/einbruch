class_name Speicherfenster
extends PopupPanel
## Planung speichern und laden: Namensfeld mit Vorschlag, darunter die gespeicherten Planungen.
## Einen vorhandenen Namen ersetzt erst der zweite Druck, damit nichts unbemerkt überschrieben wird.

signal speichern_gewuenscht
signal laden_gewuenscht(index: int)

var feld: LineEdit
var liste: ItemList
var speichern_knopf: Button
var laden_knopf: Button
var _hinweis: Label
var _leer: Label
var _bestaetigt := ""  # dieser Name darf beim nächsten Druck ersetzt werden


func _init() -> void:
	add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.16)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(380, 0)
	add_child(v)
	v.add_child(UI.label(Texte.t("plan.speichern_titel"), 18, Color(0.89, 0.71, 0.35)))
	v.add_child(UI.label(Texte.t("plan.name"), 13))
	_baue_feld(v)
	_hinweis = UI.label("", 13, Color(1.0, 0.8, 0.35))
	_hinweis.visible = false
	v.add_child(_hinweis)
	speichern_knopf = UI.button(Texte.t("plan.speichern"), _speichern)
	speichern_knopf.tooltip_text = Texte.t("plan.save_tip")
	v.add_child(speichern_knopf)
	v.add_child(HSeparator.new())
	_baue_liste(v)


func _baue_feld(v: VBoxContainer) -> void:
	feld = LineEdit.new()
	var rahmen := StyleBoxFlat.new()  # ohne Rahmen sah das Feld wie eine Überschrift aus
	rahmen.bg_color = Color(0.03, 0.04, 0.07)
	rahmen.border_color = Color(0.89, 0.71, 0.35)
	rahmen.set_border_width_all(1)
	rahmen.set_content_margin_all(6)
	feld.add_theme_stylebox_override("normal", rahmen)
	feld.text_submitted.connect(func(_t: String) -> void: _speichern())
	feld.text_changed.connect(func(_t: String) -> void: _vergiss_bestaetigung())
	v.add_child(feld)


func _baue_liste(v: VBoxContainer) -> void:
	v.add_child(UI.label(Texte.t("plan.gespeicherte"), 13))
	_leer = UI.label(Texte.t("plan.keine_gespeichert"), 13, Color(0.6, 0.64, 0.72))
	v.add_child(_leer)
	liste = ItemList.new()
	liste.custom_minimum_size = Vector2(0, 140)
	liste.item_selected.connect(_waehle)
	liste.item_activated.connect(func(i: int) -> void: _laden(i))
	v.add_child(liste)
	laden_knopf = UI.button(Texte.t("plan.laden"), func() -> void:
		var gewaehlt := liste.get_selected_items()
		if not gewaehlt.is_empty():
			_laden(gewaehlt[0]))
	laden_knopf.tooltip_text = Texte.t("plan.load_tip")
	v.add_child(laden_knopf)


func fuelle(namen: Array) -> void:
	liste.clear()
	for n in namen:
		liste.add_item(str(n))
	_leer.visible = namen.is_empty()
	liste.visible = not namen.is_empty()
	laden_knopf.disabled = true


## Zeigt das Fenster mit dem vorgeschlagenen Namen, markiert: lostippen ersetzt ihn, Enter übernimmt ihn.
func oeffne(vorschlag: String) -> void:
	feld.text = vorschlag
	_vergiss_bestaetigung()
	liste.deselect_all()
	laden_knopf.disabled = true
	popup_centered()
	feld.grab_focus()
	feld.select_all()


func _namen() -> Array:
	return range(liste.item_count).map(func(i: int) -> String: return liste.get_item_text(i))


func _waehle(i: int) -> void:
	feld.text = liste.get_item_text(i)
	laden_knopf.disabled = false
	_vergiss_bestaetigung()


func _vergiss_bestaetigung() -> void:
	_bestaetigt = ""
	_hinweis.visible = false
	speichern_knopf.text = Texte.t("plan.speichern")


func _speichern() -> void:
	var name_neu := feld.text.strip_edges()
	if name_neu in _namen() and name_neu != _bestaetigt:
		_bestaetigt = name_neu
		_hinweis.text = Texte.t("plan.name_vorhanden") % name_neu
		_hinweis.visible = true
		speichern_knopf.text = Texte.t("plan.ueberschreiben")
		return
	hide()  # die Warnung beim Speichern braucht das Fenster für sich
	speichern_gewuenscht.emit()


func _laden(i: int) -> void:
	hide()
	laden_gewuenscht.emit(i)
