extends Control
## Stadtphase im Stil des Referenz-Layouts: Titelleiste, Statusleiste,
## Stadtplan, Ortsbild, Ortskarte, Dialogkarte und Aktionsleiste unten.

var main: Node
var args: Dictionary = {}

var _selected := "kiosk"
var _stats: Label
var _clock: Label
var _map: CityMap
var _heat_bar: ProgressBar
var _loc_box: VBoxContainer
var _image_box: PanelContainer
var _dialog: Label
var _msg: Label
## Schriftgröße der Ortskarte, mit A− und A+ einstellbar (Grenzen wie im Planer)
var _text_size := 13
var _text_lbl: Label
var _schritt_box: PanelContainer
var _schritt_lbl: Label


func _ready() -> void:
	_selected = Game.target_id
	_text_size = clampi(int(Game.settings.text_size), PlannerDaten.TEXT_MIN, PlannerDaten.TEXT_MAX)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.backdrop())
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Scrollen statt abschneiden: die Stadtansicht braucht bei kleinen Fenstern mehr Höhe als vorhanden
	var rollen := ScrollContainer.new()
	rollen.set_anchors_preset(Control.PRESET_FULL_RECT)
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rollen)
	# Erste Schritte liegen über der Stadtansicht, damit sie die Höhe der Seite nicht vergrößern
	var schritt := _schritt_leiste()
	schritt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	schritt.offset_top = -78
	schritt.offset_bottom = -12
	schritt.offset_left = 12
	schritt.offset_right = -12
	add_child(schritt)
	var rand := UI.margin(root, 12)
	rand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollen.add_child(rand)

	root.add_child(_title_bar())
	root.add_child(_status_bar())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	# Breiten: Stadtplan groß, Bild und Ortskarte (rechts) etwas breiter als das Bild allein
	var map_card := _map_card()
	map_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_card.size_flags_stretch_ratio = 2.4
	body.add_child(map_card)
	var image_card := _image_card()
	image_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image_card.size_flags_stretch_ratio = 0.6
	body.add_child(image_card)
	var info_card := _info_card()
	info_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_card.size_flags_stretch_ratio = 0.9
	body.add_child(info_card)

	_msg = UI.label("", 14, Color(0.85, 0.95, 0.75))
	_msg.autowrap_mode = TextServer.AUTOWRAP_OFF
	root.add_child(_msg)
	_refresh()


# ---------------------------------------------------------------- Oberfläche

func _title_bar() -> Control:
	var row := Navigation.leiste(main, "stadt")
	var kopf := _panel(row)
	if OS.is_debug_build():
		# Entwicklerzeile unter der Kopfzeile (nur in Debug-Versionen)
		var dev := HFlowContainer.new()
		dev.add_theme_constant_override("separation", 10)
		for e in DebugPanel.zeile(main):
			dev.add_child(e)
		var box := VBoxContainer.new()
		box.add_child(kopf)
		box.add_child(dev)
		return box
	return kopf


func _status_bar() -> PanelContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_clock = UI.label("", 15, Color(0.95, 0.85, 0.5))
	_clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_clock)
	_stats = UI.label("", 15, Color(0.9, 0.92, 0.96))
	_stats.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_stats)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(UI.label(Texte.t("stadt.fahndung"), 13, Color(0.75, 0.75, 0.8)))
	_heat_bar = ProgressBar.new()
	_heat_bar.custom_minimum_size = Vector2(200, 16)
	_heat_bar.max_value = 100.0
	_heat_bar.show_percentage = false
	row.add_child(_heat_bar)
	return _panel(row)


## Infotext eines Ziels als Anzeige (der Schlüssel steht in den Daten, der Text in texte.gd)
func _info_text(ziel: Dictionary) -> String:
	var key: String = str(ziel.get("info", ""))
	return Texte.t(key) if key != "" else ""

func _map_card() -> PanelContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(UI.label(Texte.t("stadt.stadtplan"), 12, Color(0.89, 0.71, 0.35)))
	_map = CityMap.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.picked.connect(_select)
	col.add_child(_map)
	col.add_child(UI.label(Texte.t("stadt.legende"), 11, Color(0.75, 0.78, 0.85), true))
	# Gebäude der Reihenfolge: auf dem Plan, wählbar sobald freigeschaltet
	var pins: Array = []
	for id in GameData.ORDER:
		var z: Dictionary = GameData.TARGETS[id]
		pins.append({"id": id, "name": Texte.t(z.name), "pos": Vector2(z.karte[0], z.karte[1]), "active": Game.unlocked.get(id, false), "info": Texte.t("stadt.status_erreichbar" if Game.unlocked.get(id, false) else "stadt.status_gesperrt") + "\n" + _info_text(z)})
	# Einkaufsorte: anklickbar wie ein Ziel, öffnen den Laden oder das Autohaus
	pins.append({"id": "laden", "name": Texte.t("ort.laden"), "pos": Vector2(0.27, 0.70), "active": true, "info": Texte.t("ort.laden_info")})
	pins.append({"id": "autohaus", "name": Texte.t("ort.autohaus"), "pos": Vector2(0.60, 0.16), "active": true, "info": Texte.t("ort.autohaus_info")})
	pins.append({"id": "autoverleih", "name": Texte.t("ort.autoverleih"), "pos": Vector2(0.60, 0.92), "active": true, "info": Texte.t("ort.autoverleih_info")})
	pins.append({"id": "revier", "name": Texte.t("ort.revier"), "pos": Vector2(0.33, 0.21), "active": false, "info": Texte.t("ort.revier_info")})
	for o in GameData.OTHER_PLACES:
		pins.append({"id": o.id, "name": Texte.t(o.name), "pos": Vector2(o.pos[0], o.pos[1]), "active": false, "info": Texte.t(o.get("info", ""))})
	# Hehler: Verkaufsorte für die Beute in der Tasche
	for h in GameData.HEHLER_ORDER:
		pins.append({"id": "hehler_" + h, "name": Texte.t("hehler." + h), "pos": Vector2(GameData.HEHLER[h].karte[0], GameData.HEHLER[h].karte[1]), "active": true, "info": Texte.t("hehler.hinweis") + " " + Texte.t("hehler.%s.info" % h)})
	for p in pins:
		p["done"] = Game.stufe_of(p.id) > 0
	_map.set_pins(pins, _selected)
	var c := _panel(col)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(340, 0)
	return c


## Ansprechperson des Ziels: fest pro Gebäude (GameData.TARGETS[id].sprecher).
func _sprecherin(ziel: String) -> Dictionary:
	var id := str(GameData.TARGETS[ziel].sprecher)
	for e in GameData.SPRECHER:
		if str(e.id) == id:
			return e
	return GameData.SPRECHER[0]

func _image_card() -> PanelContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_image_box = PanelContainer.new()
	_image_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_image_box.add_theme_stylebox_override("panel", UI.card_style(Color(0.08, 0.11, 0.17)))
	col.add_child(_image_box)
	var dlg := PanelContainer.new()
	dlg.add_theme_stylebox_override("panel", UI.card_style(Color(0.1, 0.13, 0.2)))
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4)
	dlg.add_child(dv)
	var sprecher := _sprecherin(_selected)
	dv.add_child(UI.label(str(sprecher.name).to_upper(), 12, Color(0.97, 0.82, 0.42)))
	# Porträt der Sprecherin (Dialog)
	var sp_path := "res://assets/portraits/%s.png" % str(sprecher.bild)
	if sp_path != "" and ResourceLoader.exists(sp_path):
		var pt := TextureRect.new()
		pt.texture = load(sp_path)
		pt.custom_minimum_size = Vector2(120, 120)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dv.add_child(pt)
	_dialog = UI.label("", 14, Color(0.92, 0.92, 0.95), true)
	dv.add_child(_dialog)
	col.add_child(dlg)
	var c := _panel(col)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Mindestbreite: sonst bricht der Dialogtext so schmal um, dass die Stadtansicht unten abgeschnitten wird
	c.custom_minimum_size = Vector2(260, 0)
	return c


func _info_card() -> PanelContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(300, 0)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var kopf := HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 6)
	kopf.add_child(UI.label(Texte.t("stadt.ort"), 12, Color(0.89, 0.71, 0.35)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(sp)
	kopf.add_child(UI.label(Texte.t("plan.schrift"), 12, Color(0.85, 0.85, 0.9)))
	kopf.add_child(UI.button("A−", func() -> void: _set_text_size(_text_size - 1), 36))
	_text_lbl = UI.label(str(_text_size), 12, Color(0.85, 0.85, 0.9))
	kopf.add_child(_text_lbl)
	kopf.add_child(UI.button("A+", func() -> void: _set_text_size(_text_size + 1), 36))
	col.add_child(kopf)
	_loc_box = VBoxContainer.new()
	_loc_box.add_theme_constant_override("separation", 6)
	col.add_child(_loc_box)
	var luft := Control.new()
	luft.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(luft)
	col.add_child(_action_bar())
	var c := _panel(col)
	c.custom_minimum_size = Vector2(300, 0)
	return c


func _set_text_size(v: int) -> void:
	_text_size = clampi(v, PlannerDaten.TEXT_MIN, PlannerDaten.TEXT_MAX)
	_text_lbl.text = str(_text_size)
	_refresh()


func _with_icon(b: Button, icon_name: String) -> Button:
	var tex := UI.icon(icon_name)
	if tex != null:
		b.icon = tex
		b.expand_icon = false
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	return b


## Handlungen am gewählten Ort, unter den Ortsangaben (untereinander, volle Breite)
func _action_bar() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.add_child(_handlung_knopf(Texte.t("stadt.umsehen"), "look", _on_look, Texte.t("stadt.hint_umsehen")))
	col.add_child(_handlung_knopf(Texte.t("stadt.sprechen"), "talk", _on_informant, Texte.t("stadt.hint_informant")))
	col.add_child(UI.label(Texte.t("stadt.erklaer_umsehen"), _text_size - 2, Color(0.85, 0.88, 0.93), true))
	col.add_child(UI.label(Texte.t("stadt.erklaer_informant"), _text_size - 2, Color(0.85, 0.88, 0.93), true))
	return col


## Handlungsknopf am Ort: gerahmt, heller Grund und größere Schrift, damit er vom Text abgesetzt ist
func _handlung_knopf(text: String, icon_name: String, cb: Callable, hint: String) -> Button:
	var b := _with_icon(UI.button(text, cb, 0), icon_name)
	b.tooltip_text = hint
	b.custom_minimum_size = Vector2(0, 56)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", _text_size + 2)
	b.add_theme_color_override("font_color", Color(0.97, 0.95, 0.9))
	for zustand in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.22, 0.32, 0.46) if zustand == "hover" else Color(0.16, 0.24, 0.36)
		sb.border_color = Color(0.97, 0.85, 0.55)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		sb.set_content_margin_all(8)
		b.add_theme_stylebox_override(zustand, sb)
	return b


func _panel(content: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.card_style())
	p.add_child(content)
	return p


# ---------------------------------------------------------------- Inhalt

func _refresh() -> void:
	_zeige_stadtkopf()
	var t: Dictionary = GameData.target_now(Game.stufe_of(_selected), _selected)
	_dialog.text = "„%s“" % Texte.t(t.dialog)
	_map.set_pins(_map.pins, _selected)
	for c in _loc_box.get_children():
		c.queue_free()
	var erfolgreich := Game.stufe_of(_selected) > 0
	_baue_ortskopf(t, erfolgreich)
	var lvl: int = int(Game.intel.get(_selected, 0))
	_baue_fakten(t, Game.quelle_of(_selected))
	_baue_bedarf(t, lvl)
	_loc_box.add_child(UI.label(Texte.t("stadt.ermittlung") % _ermittlung_text(lvl), _text_size, Color(0.6, 0.85, 1.0), true))
	if lvl >= 2:
		_loc_box.add_child(UI.label(Texte.t("plan.beutewert") % GameData.loot_text(t, lvl), _text_size, Color(0.97, 0.85, 0.55)))
	if erfolgreich:
		_loc_box.add_child(UI.label(Texte.t("stadt.erfolgreich"), _text_size + 2, Color(0.55, 0.92, 0.55)))
	_refresh_image()

# Kopf der Stadt: Schritt, Uhrzeit, Geld und Fahndung
func _zeige_stadtkopf() -> void:
	var schritt := Game.stadt_schritt()
	_schritt_box.visible = schritt != ""
	if schritt != "":
		_schritt_lbl.text = Texte.t("stadt.schritt." + schritt)
	_clock.text = Texte.t("stadt.tag") % [Game.day, Game.clock_text()]
	_stats.text = Texte.t("stadt.geld") % _fmt(Game.money)
	_heat_bar.value = Game.heat

# Name, Hinweis und Beschreibung des Ortes; der Name ist grün, wenn der Einbruch gelang
func _baue_ortskopf(t: Dictionary, erfolgreich: bool) -> void:
	var name_col := Color(0.55, 0.92, 0.55) if erfolgreich else Color(0.97, 0.85, 0.55)
	_loc_box.add_child(UI.label(Texte.t(t.name), _text_size + 6, name_col))
	if t.has("info"):
		_loc_box.add_child(UI.label(Texte.t(t.info), _text_size, Color(0.89, 0.71, 0.35), true))
	_loc_box.add_child(UI.label(Texte.t(t.desc), _text_size, Color(0.92, 0.92, 0.95), true))

# Sichtbare Fakten des Ortes, die Polizeizeit steht immer obenan
func _baue_fakten(t: Dictionary, q: Dictionary) -> void:
	var shown_facts: Array = []
	for f in t.facts:
		if _fakt_sichtbar(str(f[0]), q):
			shown_facts.append(f)
	# Polizeizeit ist immer bekannt (Original: PoliceTime wird immer angezeigt)
	shown_facts.insert(0, [Texte.t("stadt.polizeizeit"), Texte.t("stadt.polizeizeit_wert") % GameData.police_text(t, bool(q.get("inf", false)))])
	for f in shown_facts:
		var h := HBoxContainer.new()
		var k := UI.label(Texte.t(GameData.FAKTEN.get(f[0], f[0])), _text_size, Color(0.7, 0.75, 0.82))
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(k)
		h.add_child(UI.label(Texte.t(str(f[1])), _text_size))
		h.add_child(_hilfe_knopf(k.text))
		_loc_box.add_child(h)

# Was der Einbruch braucht: Komplexität und die Fähigkeiten, je nach Wissensstand genau oder grob
func _baue_bedarf(t: Dictionary, lvl: int) -> void:
	var req := VBoxContainer.new()
	var komplex := HBoxContainer.new()
	komplex.add_child(UI.label(Texte.t("lex.29.term"), _text_size - 2, Color(0.8, 0.85, 0.9)))
	komplex.add_child(_hilfe_knopf(Texte.t("lex.29.term")))
	req.add_child(komplex)
	for skill in t.bedarf:
		var nm: String = Texte.t({"TECH": "skill.technik", "FORCE": "skill.kampf", "ELECTRONICS": "skill.elektronik", "FAHREN": "skill.fahren"}.get(skill, skill))
		var wert := int(t.bedarf[skill].wert)
		var txt := ""
		if lvl == 0:
			txt = Texte.t("stadt.skill_unbekannt") % nm
		elif lvl == 1:
			txt = Texte.t("stadt.skill_ca") % [nm, int(round(wert / 5.0)) * 5]
		else:
			txt = Texte.t("stadt.skill_ab") % [nm, wert, Texte.t(t.bedarf[skill].grund)]
		req.add_child(UI.label(txt, _text_size - 2, Color(0.8, 0.85, 0.9), true))
	_loc_box.add_child(UI.fold(Texte.t("stadt.braucht"), req, true))


## Ermittlungstext: je nach Aktionen (Umsehen einmal oder zweimal, Informant).
## Welche Fakten sichtbar sind: Lage und Öffnungszeiten ab Umsehen 1x, Wache und Überwachung ab Umsehen 2x, Besonderheit über den Informanten.
func _fakt_sichtbar(name: String, q: Dictionary) -> bool:
	var n := int(q.get("look", 0))
	if name == "besonderheit":
		return bool(q.get("inf", false))  # Insiderwissen gibt es nur über den Informanten
	if name == "wache" or name == "ueberwachung":
		return n >= 2  # erst beim zweiten Umsehen
	return n >= 1  # Lage, Öffnungszeiten: schon beim ersten Umsehen


func _ermittlung_text(_lvl: int) -> String:
	return Texte.t(Game.ermittlung_key(_selected))


func _refresh_image() -> void:
	for c in _image_box.get_children():
		c.queue_free()
	# Ortsbild: Foto, falls vorhanden. Sonst die gezeichnete Fassade aus dem Grundriss.
	var photo_path := "res://assets/art/location_%s.png" % _selected
	if not ResourceLoader.exists(photo_path):
		photo_path = "res://assets/art/location_%s.jpg" % _selected
	if ResourceLoader.exists(photo_path):
		var pic := TextureRect.new()
		pic.texture = load(photo_path)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(0, 120)  # klein halten: die Stadtansicht muss im 900-Pixel-Fenster passen
		pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_image_box.add_child(pic)
		return
	var art := BuildingArt.new()
	art.map = GameData.TARGETS[_selected].map
	art.custom_minimum_size = Vector2(0, 240)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_image_box.add_child(art)


func _select(id: String) -> void:
	# Hehler: immer offen und wie Laden und Autohaus ohne Zeitkosten; ohne Beute steht dort der Hinweis
	if id.begins_with("hehler_"):
		main.go("hehler", {"id": id.trim_prefix("hehler_")})
		return
	# Laden und Autohaus: direkt öffnen, dort wird gekauft
	if id == "laden" or id == "autohaus":
		main.go("shop", {"kind": id})
		return
	if id == "autoverleih":
		main.go("shop", {"kind": "verleih"})
		return
	if not GameData.TARGETS.has(id) or not Game.unlocked.get(id, false):
		return
	_selected = id
	Game.target_id = id
	_refresh()


func _on_look() -> void:
	var q: Dictionary = Game.quelle_of(_selected)
	q["look"] = mini(int(q.get("look", 0)) + 1, 2)
	Game.ermittlung_quelle[_selected] = q
	Game.intel[_selected] = Game.intel_level(_selected)
	Game.advance_hours(1.0)
	_log(Texte.t("stadt.log_umsehen"))


func _on_informant() -> void:
	if bool(Game.quelle_of(_selected).get("inf", false)):
		_msg.text = Texte.t("stadt.erm_inf_bereits")
		return
	var price: int = int(GameData.TARGETS[_selected].price_intel)
	if Game.money < price:
		_msg.text = Texte.t("stadt.zu_wenig_geld")
		return
	Game.money -= price
	var q: Dictionary = Game.quelle_of(_selected)
	q["inf"] = true
	Game.ermittlung_quelle[_selected] = q
	Game.intel[_selected] = Game.intel_level(_selected)
	Game.advance_hours(0.5)
	_log(Texte.t("stadt.log_informant"))


## Erste Schritte in der Stadt: ein Hinweis nach dem anderen, mit Weiter und Ausblenden.
func _schritt_leiste() -> PanelContainer:
	_schritt_box = PanelContainer.new()
	_schritt_box.add_theme_stylebox_override("panel", UI.card_style())
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 10)
	zeile.add_child(UI.label(Texte.t("stadt.schritt.titel") + ":", _text_size, Color(0.89, 0.71, 0.35)))
	_schritt_lbl = UI.label("", _text_size, Color(0.92, 0.92, 0.95), true)
	_schritt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(_schritt_lbl)
	zeile.add_child(UI.button(Texte.t("stadt.schritt.weiter"), _schritt_weiter, 110))
	zeile.add_child(UI.button(Texte.t("stadt.schritt.ausblenden"), _schritt_ausblenden, 120))
	_schritt_box.add_child(zeile)
	return _schritt_box


func _schritt_weiter() -> void:
	Game.hints_seen["stadt_" + Game.stadt_schritt()] = true
	Game.save_game()
	_refresh()


func _schritt_ausblenden() -> void:
	Game.hints_seen["stadt_aus"] = true
	Game.save_game()
	_refresh()


## „?“ neben einem Begriff: öffnet das Lexikon mit diesem Begriff als Suche.
func _hilfe_knopf(begriff: String) -> Button:
	var b := Button.new()
	b.text = "?"
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", _text_size - 1)
	b.add_theme_color_override("font_color", Color(0.97, 0.85, 0.55))
	b.pressed.connect(func() -> void: main.open_lexikon(begriff))
	return b


func _log(text: String) -> void:
	_msg.text = text
	_refresh()


func _fmt(n: int) -> String:
	return GameData.geld(n)
