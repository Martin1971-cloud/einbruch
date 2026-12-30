extends Control
## Spielstände: drei Plätze mit Übersicht. Laden, neu beginnen (mit Bestätigung), löschen (mit Sicherung).

var main
var args: Dictionary = {}
var _rows: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.backdrop("res://assets/art/bg_einbruch.webp"))
	var schleier := ColorRect.new()
	schleier.color = Color(0, 0, 0, 0.45)
	schleier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	schleier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(schleier)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.margin(root, 40))
	var overlay := bool(args.get("overlay", false))
	# Als Überlagerung liegt das Fenster unter der Leiste; sonst gibt es keine Leiste, also einen Zurück-Knopf
	var head := HBoxContainer.new()
	var titel := Texte.t("slots.titel_neu") if str(args.get("mode", "alle")) == "neu" else Texte.t("slots.titel")
	head.add_child(UI.label(titel, 26, Color(0.97, 0.82, 0.42)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	if not overlay:
		head.add_child(UI.button(Texte.t("slots.zurueck"), _zurueck, 140))
	root.add_child(head)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 12)
	root.add_child(_rows)
	root.add_child(UI.label(Texte.t("slots.hinweis"), 13, Color(0.7, 0.74, 0.8), true))
	_fill()


## Nur ohne Überlagerung (vom Titel aus) gibt es diesen Weg zurück zum Titel.
func _zurueck() -> void:
	main.go("title")


func _fill() -> void:
	for c in _rows.get_children():
		c.queue_free()
	for n in range(1, Game.SLOTS + 1):
		_rows.add_child(_row(n))


func _row(n: int) -> Control:
	var info: Dictionary = Game.slot_info(n)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.card_style(Color(0.06, 0.08, 0.13, 0.96)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	card.add_child(h)
	var txt := VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(txt)
	if info.get("leer", true):
		txt.add_child(UI.label(Texte.t("slots.leer") % n, 16, Color(0.7, 0.72, 0.78)))
	elif info.get("defekt", false):
		txt.add_child(UI.label(Texte.t("slots.stand_unlesbar") % n, 16, Color(1, 0.6, 0.5)))
	else:
		var pl: String = " · " + {"fahndung": "Fahndung zu hoch", "pleite": "Pleite"}.get(str(info.pleite), "") if str(info.pleite) != "" else ""
		txt.add_child(UI.label(Texte.t("slots.info") % [n, int(info.tag), _fmt(int(info.geld)), pl], 16, Color(0.92, 0.9, 0.85)))
		txt.add_child(UI.label(Texte.t("slots.einbrueche") % int(info.einbrueche), 13, Color(0.75, 0.8, 0.88)))
	if str(args.get("mode", "alle")) == "neu":
		h.add_child(UI.button(Texte.t("slots.neu_hier"), func(): _new(n), 200))
	if bool(args.get("overlay", false)):
		h.add_child(UI.button(Texte.t("slots.speichern"), func(): _save(n), 140))
	if not info.get("leer", true) and not info.get("defekt", false):
		h.add_child(UI.button(Texte.t("slots.laden"), func(): _load(n), 130))
		h.add_child(UI.button(Texte.t("slots.loeschen"), func(): _ask_delete(n), 120))
	return card


func _load(n: int) -> void:
	if Game.load_game(n):
		main.go("town")
	else:
		main.show_error(Game.last_error if Game.last_error != "" else Texte.t("fehler.allgemein"), Texte.t("slots.fehler_hinweis"))


func _new(n: int) -> void:
	if Game.slot_info(n).get("leer", true):
		_frage_hinweise(n)
		return
	var d := ConfirmationDialog.new()
	d.title = Texte.t("slots.ueberschreiben_titel")
	d.dialog_text = Texte.t("slots.ueberschreiben_text") % n
	d.ok_button_text = Texte.t("slots.ueberschreiben_ok")
	d.cancel_button_text = Texte.t("ui.abbrechen")
	add_child(d)
	d.confirmed.connect(func(): _frage_hinweise(n))
	d.popup_centered()


## Vor dem ersten Start: mit oder ohne Hinweise. Wer ohne Hinweise spielt, bekommt keine eingeblendet.
func _frage_hinweise(n: int) -> void:
	var d := ConfirmationDialog.new()
	d.title = Texte.t("slots.hilfe_titel")
	d.dialog_text = Texte.t("slots.hilfe_text")
	# Alle Knöpfe selbst anlegen, damit die Reihenfolge stimmt: ohne, kurz, ausführlich, abbrechen
	d.get_ok_button().hide()
	d.get_cancel_button().hide()
	d.add_button(Texte.t("slots.hilfe_ohne"), true, "ohne")
	d.add_button(Texte.t("slots.hilfe_mit"), true, "kurz")
	d.add_button(Texte.t("slots.hilfe_ausf"), true, "ausfuehrlich")
	d.add_button(Texte.t("ui.abbrechen"), true, "abbrechen")
	add_child(d)
	d.custom_action.connect(_hinweis_aktion.bind(n))
	d.popup_centered()


func _hinweis_aktion(aktion: String, n: int) -> void:
	match aktion:
		"ohne":
			_beginne(n, false, false)
		"kurz":
			_beginne(n, true, false)
		"ausfuehrlich":
			_beginne(n, true, true)


func _beginne(n: int, hinweise: bool, ausfuehrlich: bool) -> void:
	Game.new_game_in_slot(n, hinweise, ausfuehrlich)
	main.go("intro", {"danach": "town"})


## Aus dem Spiel heraus: auf einen leeren Platz direkt, auf einen belegten nach Bestätigung.
func _save(n: int) -> void:
	if Game.slot_info(n).get("leer", true):
		Game.save_to_slot(n)
		_fill()
		return
	var d := ConfirmationDialog.new()
	d.title = Texte.t("slots.ueberschreiben_titel")
	d.dialog_text = Texte.t("slots.speichern_text") % n
	d.ok_button_text = Texte.t("slots.ueberschreiben_ok")
	d.cancel_button_text = Texte.t("ui.abbrechen")
	add_child(d)
	d.confirmed.connect(func(): Game.save_to_slot(n); _fill())
	d.popup_centered()


func _ask_delete(n: int) -> void:
	var d := ConfirmationDialog.new()
	d.title = Texte.t("slots.loeschen_titel")
	d.dialog_text = Texte.t("slots.loeschen_text") % n
	d.ok_button_text = Texte.t("slots.loeschen_ok")
	d.cancel_button_text = Texte.t("ui.abbrechen")
	add_child(d)
	d.confirmed.connect(func(): Game.delete_slot(n); _fill())
	d.popup_centered()


func _fmt(v: int) -> String:
	return GameData.geld(v)
