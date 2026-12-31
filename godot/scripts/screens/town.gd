extends Control
## Stadtphase im Stil des Referenz-Layouts: Titelleiste, Statusleiste,
## Stadtplan, Ortsbild, Ortskarte, Dialogkarte und Aktionsleiste unten.

var main: Node
var args: Dictionary = {}

var _selected := "kiosk"
var _ort := ""  # angesehener Ort ohne Planung; leer: das Ziel
var _gespraech: Control
var _stats: Label
var _clock: Label
var _map: CityMap
var _heat_bar: ProgressBar
var _loc_box: VBoxContainer
var _image_box: PanelContainer
var _dialog: Label
## Schriftgröße der Ortskarte, mit A− und A+ einstellbar (Grenzen wie im Planer)
var _text_size := 13
var _text_lbl: Label
var _schritt_box: PanelContainer
var _schritt_lbl: Label
var _schritt_titel: Label
var _nav: Control  # Navigationsleiste mit dem Zielschild
const SCHRITT_SCHRIFT_MIN := 17  # der Hinweis soll größer sein als der übrige Text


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
	_haenge_schritt_an(rollen)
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
	for karte in [map_card, image_card, info_card]:
		UI.weicht(karte, karte, true)

	_refresh()


# ---------------------------------------------------------------- Oberfläche

func _title_bar() -> Control:
	_nav = Navigation.leiste(main, "stadt")
	var kopf := _panel(_nav)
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
		var ansicht: bool = o.get("ansicht", false)
		var info := Texte.t(o.get("info", ""))
		if ansicht:
			info = Texte.t("stadt.keine_planung") + "\n" + info
		pins.append({"id": o.id, "name": Texte.t(o.name), "pos": Vector2(o.pos[0], o.pos[1]), "active": ansicht, "nur_ansicht": ansicht, "info": info})
	# Hehler: Verkaufsorte für die Beute in der Tasche
	for h in GameData.HEHLER_ORDER:
		pins.append({"id": "hehler_" + h, "name": Texte.t("hehler." + h), "pos": Vector2(GameData.HEHLER[h].karte[0], GameData.HEHLER[h].karte[1]), "active": true, "info": Texte.t("hehler.hinweis") + " " + Texte.t("hehler.%s.info" % h)})
	for p in pins:
		p["done"] = Game.stufe_of(p.id) > 0
	_map.set_pins(pins, _selected)
	var c := UI.klappbar("stadt.karte", Texte.t("stadt.stadtplan"), col)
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
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4)
	var sprecher := _sprecherin(_selected)
	var dlg := UI.klappbar("stadt.gespraech", str(sprecher.name), dv)
	dlg.add_theme_stylebox_override("panel", UI.card_style(Color(0.1, 0.13, 0.2)))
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
	_gespraech = dlg
	var c := UI.klappbar("stadt.vor_ort", Texte.t("stadt.vor_ort"), col)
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
	var c := UI.klappbar("stadt.ort", Texte.t("stadt.ort"), col)
	c.custom_minimum_size = Vector2(300, 0)
	return c


func _set_text_size(v: int) -> void:
	_text_size = clampi(v, PlannerDaten.TEXT_MIN, PlannerDaten.TEXT_MAX)
	_text_lbl.text = str(_text_size)
	_refresh()


func _panel(content: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.card_style())
	p.add_child(content)
	return p


# ---------------------------------------------------------------- Inhalt

func _refresh() -> void:
	_zeige_stadtkopf()
	_gespraech.visible = _ort == ""
	_map.set_pins(_map.pins, _ort if _ort != "" else _selected)
	for c in _loc_box.get_children():
		c.queue_free()
	if _ort != "":
		_zeige_ort(_ort_daten(_ort))
		return
	var t: Dictionary = GameData.target_now(Game.stufe_of(_selected), _selected)
	_dialog.text = "„%s“" % Texte.t(t.dialog)
	var erfolgreich := Game.stufe_of(_selected) > 0
	_baue_ortskopf(t, erfolgreich)
	var lvl := Game.intel_level(_selected)
	_baue_fakten(t)
	_baue_bedarf(t, lvl)
	var alle := GameData.ERKENNTNISSE.size()
	_loc_box.add_child(UI.label(Texte.t("stadt.stand") % [alle - Game.offen(_selected).size(), alle], _text_size, Color(0.6, 0.85, 1.0), true))
	if Game.wert_stufe(_selected) >= 2:
		_loc_box.add_child(UI.label(Texte.t("plan.beutewert") % GameData.loot_text(t, 2), _text_size, Color(0.97, 0.85, 0.55)))
	if erfolgreich:
		_loc_box.add_child(UI.label(Texte.t("stadt.erfolgreich"), _text_size + 2, Color(0.55, 0.92, 0.55)))
	_refresh_image(_selected)


## Ein Ort ohne Grundriss: Name, Beschreibung, Bild und der Hinweis, dass hier noch nichts geplant wird.
func _zeige_ort(o: Dictionary) -> void:
	_loc_box.add_child(UI.label(Texte.t(o.name), _text_size + 6, Color(0.97, 0.85, 0.55), true))
	_loc_box.add_child(UI.label(Texte.t(o.info), _text_size, Color(0.92, 0.92, 0.95), true))
	_loc_box.add_child(UI.label(Texte.t("stadt.keine_planung"), _text_size + 2, Color(1.0, 0.65, 0.5), true))
	_refresh_image(o.id)


func _ort_daten(id: String) -> Dictionary:
	for o in GameData.OTHER_PLACES:
		if o.id == id and o.get("ansicht", false):
			return o
	return {}

# Kopf der Stadt: Schritt, Uhrzeit, Geld und Fahndung
func _zeige_stadtkopf() -> void:
	var schritt := Game.stadt_schritt()
	_schritt_box.visible = schritt != ""
	if schritt != "":
		_schritt_lbl.text = Texte.t("stadt.schritt." + schritt)
		for l in [_schritt_titel, _schritt_lbl]:
			l.add_theme_font_size_override("font_size", maxi(_text_size + 4, SCHRITT_SCHRIFT_MIN))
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
func _baue_fakten(t: Dictionary) -> void:
	var shown_facts: Array = []
	for f in t.facts:
		if Game.kennt(_selected, GameData.FAKT_ERKENNTNIS.get(str(f[0]), "")):
			shown_facts.append(f)
	# Polizeizeit ist immer bekannt (Original: PoliceTime wird immer angezeigt), genau nur vom Informanten
	shown_facts.insert(0, [Texte.t("stadt.polizeizeit"), Texte.t("stadt.polizeizeit_wert") % GameData.police_text(t, Game.kennt(_selected, "informant"))])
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
	_loc_box.add_child(UI.klappbar("stadt.braucht", Texte.t("stadt.braucht"), req))


func _refresh_image(id: String) -> void:
	for c in _image_box.get_children():
		c.queue_free()
	# Ortsbild: Foto, falls vorhanden. Sonst die gezeichnete Fassade aus dem Grundriss.
	var photo_path := "res://assets/art/location_%s.png" % id
	if not ResourceLoader.exists(photo_path):
		photo_path = "res://assets/art/location_%s.jpg" % id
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
	art.map = GameData.TARGETS[id].map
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
	if not _ort_daten(id).is_empty():
		_ort = id
		_refresh()
		return
	if not GameData.TARGETS.has(id) or not Game.unlocked.get(id, false):
		return
	_ort = ""
	_selected = id
	Game.target_id = id
	_nav = Navigation.ersetze(_nav, Navigation.leiste(main, "stadt"))  # das Zielschild zeigt sofort das neue Ziel
	_refresh()


## Erste Schritte stehen unter der Stadtansicht: die Ansicht endet darüber, damit der Hinweis nichts verdeckt.
func _haenge_schritt_an(rollen: ScrollContainer) -> void:
	var leiste := _schritt_leiste()
	leiste.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	leiste.offset_left = 12
	leiste.offset_right = -12
	leiste.offset_top = -12
	leiste.offset_bottom = -12
	add_child(leiste)
	var platz := func() -> void: rollen.offset_bottom = -(leiste.size.y + 16.0) if leiste.visible else 0.0
	leiste.resized.connect(platz)
	leiste.visibility_changed.connect(platz)


## Erste Schritte in der Stadt: ein Hinweis nach dem anderen, mit Weiter und Ausblenden.
func _schritt_leiste() -> PanelContainer:
	_schritt_box = PanelContainer.new()
	var stil := UI.card_style(Color(0.2, 0.15, 0.05, 0.98))  # warmer Grund und Goldrand: fällt auf
	stil.border_color = Color(0.97, 0.82, 0.42)
	stil.set_border_width_all(2)
	_schritt_box.add_theme_stylebox_override("panel", stil)
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 10)
	_schritt_titel = UI.label(Texte.t("stadt.schritt.titel") + ":", 0, Color(0.97, 0.82, 0.42))
	zeile.add_child(_schritt_titel)
	_schritt_lbl = UI.label("", 0, Color(1.0, 0.97, 0.9), true)
	_schritt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(_schritt_lbl)
	zeile.add_child(UI.primary(Texte.t("stadt.schritt.weiter"), _schritt_weiter, 110))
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


func _fmt(n: int) -> String:
	return GameData.geld(n)
