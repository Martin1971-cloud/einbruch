class_name Handel
extends VBoxContainer
## Das Handelsfenster für Laden, Autohaus, Verleih und Hehler: links das Angebot des Händlers, rechts dein Besitz,
## unten das gewählte Stück mit seinen Knöpfen. Gehandelt wird überall gleich; wer verkauft, wird vorher gefragt.
##
## Eine Ware: {id, name, zeile (Preisangabe), info, bild (Pfad oder ""), gruppe (Überschrift oder ""),
## sperre (Grund oder ""), aktionen: [{text, tun: Callable, frage (Rückfrage oder ""), aus (nicht möglich)}]}

const KACHEL := Vector2(176, 176)
const BILD := 72
const GOLD := Color(0.89, 0.71, 0.35)

var kacheln := {}  # "seite:id" -> Button
var knoepfe: Array[Button] = []  # die Knöpfe zum gewählten Stück
var rueckfrage: ConfirmationDialog
var _wahl := ""
var _waren := {}  # "seite:id" -> Ware
var _spalten: HBoxContainer
var _detail: HBoxContainer
var _konto: Label
var _meldung: Label


func _init() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_spalten = HBoxContainer.new()
	_spalten.add_theme_constant_override("separation", 14)
	_spalten.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_spalten)
	var unten := PanelContainer.new()
	unten.add_theme_stylebox_override("panel", UI.card_style(Color(0.05, 0.07, 0.12, 0.92)))
	add_child(unten)
	_detail = HBoxContainer.new()
	_detail.add_theme_constant_override("separation", 16)
	_detail.custom_minimum_size = Vector2(0, 104)
	unten.add_child(_detail)
	var fuss := HBoxContainer.new()
	add_child(fuss)
	_meldung = UI.label("", 15, Color(0.85, 0.95, 0.75))
	_meldung.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fuss.add_child(_meldung)
	_konto = UI.label("", 20, Color(0.95, 0.85, 0.5))
	_konto.autowrap_mode = TextServer.AUTOWRAP_OFF
	fuss.add_child(_konto)


func melde(text: String) -> void:
	_meldung.text = text


## Baut das Fenster neu auf. links/rechts: {titel, waren, hinweis (Control oder null)}.
func zeige(links: Dictionary, rechts: Dictionary) -> void:
	_konto.text = Texte.t("handel.konto") % GameData.geld(Game.money)
	for alt in _spalten.get_children():
		_spalten.remove_child(alt)
		alt.queue_free()
	kacheln = {}
	_waren = {}
	_spalte("angebot", links)
	_spalte("besitz", rechts)
	_waehle(_wahl if _waren.has(_wahl) else _erste())


## Ohne eigene Wahl steht das erste Stück da, das zu haben ist.
func _erste() -> String:
	for key in _waren:
		if str(_waren[key].get("sperre", "")) == "":
			return key
	return ""


func _spalte(seite: String, daten: Dictionary) -> void:
	var inhalt := VBoxContainer.new()
	inhalt.add_theme_constant_override("separation", 8)
	inhalt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if daten.get("hinweis") != null:
		inhalt.add_child(daten.hinweis)
	var waren: Array = daten.waren
	if waren.is_empty() and daten.get("hinweis") == null:
		inhalt.add_child(UI.label(Texte.t("handel.nichts"), 14, Color(0.7, 0.75, 0.82)))
	var raster: HFlowContainer = null
	var gruppe := ""
	for ware in waren:
		if raster == null or str(ware.get("gruppe", "")) != gruppe:
			gruppe = str(ware.get("gruppe", ""))
			raster = _raster(inhalt, seite, gruppe)
		var key := "%s:%s" % [seite, ware.id]
		_waren[key] = ware
		kacheln[key] = _kachel(key, ware)
		raster.add_child(kacheln[key])
	var rollen := ScrollContainer.new()
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollen.add_child(inhalt)
	var karte := UI.klappbar("handel." + seite, str(daten.titel), rollen)
	karte.add_theme_stylebox_override("panel", UI.card_style(Color(0.05, 0.07, 0.12, 0.82)))
	karte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	karte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_spalten.add_child(karte)
	UI.weicht(karte, karte, true)


func _raster(inhalt: VBoxContainer, seite: String, gruppe: String) -> HFlowContainer:
	var raster := HFlowContainer.new()
	raster.add_theme_constant_override("h_separation", 8)
	raster.add_theme_constant_override("v_separation", 8)
	if gruppe == "":
		inhalt.add_child(raster)
	else:
		var bereich := UI.klappbar("handel.%s.%s" % [seite, gruppe], gruppe, raster)
		bereich.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		inhalt.add_child(bereich)
	return raster


func _kachel(key: String, ware: Dictionary) -> Button:
	var b := Button.new()
	var sperre := str(ware.get("sperre", ""))
	b.text = "%s\n%s" % [ware.name, ware.zeile]
	if sperre != "":
		b.text += "\n" + Texte.t("handel.gesperrt")
		b.modulate = Color(1, 1, 1, 0.55)  # ausgegraut, aber anwählbar: unten steht, warum
	b.custom_minimum_size = KACHEL
	b.toggle_mode = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13)
	_setze_bild(b, str(ware.get("bild", "")))
	b.tooltip_text = sperre if sperre != "" else str(ware.get("info", ""))
	for zustand in [["normal", 0.4, 1], ["hover", 0.8, 1], ["pressed", 1.0, 3], ["hover_pressed", 1.0, 3]]:
		var rahmen := UI.card_style(Color(0.1, 0.13, 0.2, 0.9))
		rahmen.border_color = Color(GOLD, zustand[1])
		rahmen.set_border_width_all(zustand[2])
		rahmen.shadow_size = 0
		b.add_theme_stylebox_override(zustand[0], rahmen)
	b.pressed.connect(func() -> void: _waehle(key))
	return b


func _setze_bild(b: Button, pfad: String) -> void:
	if pfad == "" or not ResourceLoader.exists(pfad):
		return
	b.icon = load(pfad)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", BILD if not pfad.contains("fahrzeuge") else int(KACHEL.x) - 16)


func _waehle(key: String) -> void:
	_wahl = key
	for k in kacheln:
		kacheln[k].set_pressed_no_signal(k == key)
	for alt in _detail.get_children():
		_detail.remove_child(alt)
		alt.queue_free()
	knoepfe = []
	if key == "":
		return
	var ware: Dictionary = _waren[key]
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(UI.label("%s  ·  %s" % [ware.name, ware.zeile], 18, Color(0.97, 0.85, 0.55)))
	var sperre := str(ware.get("sperre", ""))
	if sperre != "":
		text.add_child(UI.label(sperre.strip_edges().trim_prefix("·").strip_edges(), 14, Color(1.0, 0.6, 0.45), true))
	text.add_child(UI.label(str(ware.get("info", "")), 13, Color(0.86, 0.9, 0.95), true))
	_detail.add_child(text)
	for aktion in ware.aktionen:
		var b := UI.primary(str(aktion.text), _ausfuehren.bind(aktion), 200)
		b.disabled = sperre != "" or bool(aktion.get("aus", false))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		knoepfe.append(b)
		_detail.add_child(b)


func _ausfuehren(aktion: Dictionary) -> void:
	if str(aktion.get("frage", "")) == "":
		aktion.tun.call()
	else:
		frage(str(aktion.frage), aktion.tun)


## Rückfrage vor jedem Verkauf.
func frage(text: String, tun: Callable) -> void:
	if rueckfrage != null:
		rueckfrage.queue_free()
	rueckfrage = ConfirmationDialog.new()
	rueckfrage.title = Texte.t("handel.verkaufen")
	rueckfrage.dialog_text = text
	rueckfrage.ok_button_text = Texte.t("handel.verkaufen")
	rueckfrage.cancel_button_text = Texte.t("ui.abbrechen")
	rueckfrage.confirmed.connect(tun)
	add_child(rueckfrage)
	rueckfrage.popup_centered()
