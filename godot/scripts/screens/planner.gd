extends PlannerAktion
## Planungsphase: großer Grundriss in der Mitte, links Karten zum Vorbereiten, rechts als Einschub
## Schritte, Hinweise und Person, Zeitplan unten.
## Der Aufbau der Oberfläche. Die Regeln stehen in planner_daten.gd und planner_aktion.gd.

func _ready() -> void:
	_text_size = clampi(int(Game.settings.text_size), TEXT_MIN, TEXT_MAX)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_baue_hintergrund()
	_lade_planung()
	var root := _baue_rahmen()
	root.add_child(_header())
	root.add_child(_baue_banner())
	_baue_spalten(root)
	_refresh_all()
	if not Game.team.is_empty():
		_setze_person(Game.team[0].id)
	_on_preview()
	_zeige_notiz("")
	if not Game.auswahl_uebernommen():
		UI.hinweis(self, Texte.t("hint.achtung"), Texte.t("plan.team_offen"))
	get_tree().process_frame.connect(_zeige_startetage, CONNECT_ONE_SHOT)  # erst dann kennt der Grundriss seine Größe

# Neutraler Hintergrund und Büro-Bild über die ganze Fläche, nur schwach sichtbar: Menüs stehen davor
func _baue_hintergrund() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.11)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var pic := UI.backdrop("res://assets/art/bg_schreibtisch.webp")
	pic.modulate = Color(1, 1, 1, 0.5)
	add_child(pic)

# Ziel der aktuellen Stufe, Startfelder des Teams und leere Planungen je Person
func _lade_planung() -> void:
	target = GameData.target_now(Game.stufe_of(Game.target_id), Game.target_id)
	var felder := Sim.start_cells(target, Game.team.size())
	for i in range(Game.team.size()):
		var c: Dictionary = Game.team[i]
		plans[c.id] = []
		c["start"] = felder[i]
	_build_options()

# Außenrahmen mit Scroll-Behälter: vertikal scrollbar, damit die Planung auch auf kleinen Bildschirmen ins Fenster passt
func _baue_rahmen() -> VBoxContainer:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	# Die ganze Fläche ausfüllen: Außenrand, Inhalt und Zeilen wachsen mit dem Fenster
	var mg := UI.margin(root, 12)
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(mg)
	return root

# Obere Reihe: Informationen und Grundriss; darunter die Zeitleiste, so hoch wie das Team sie braucht.
func _baue_spalten(root: VBoxContainer) -> void:
	var row_a := HBoxContainer.new()
	row_a.add_theme_constant_override("separation", 10)
	row_a.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(row_a)
	var links := _linke_karten()
	row_a.add_child(links.rand)
	row_a.add_child(links)
	row_a.add_child(_center_column())  # Grundriss in der Mitte
	_baue_einschub()
	row_a.add_child(_einschub.rand)
	var row_b := HBoxContainer.new()
	row_b.add_theme_constant_override("separation", 10)
	# Die Zeitleiste nimmt nur ihre Mindesthöhe, der Rest gehört dem Grundriss; die Phasenansicht bekommt ein Drittel
	row_a.size_flags_stretch_ratio = 2.0
	row_b.size_flags_vertical = Control.SIZE_FILL
	_zeit_reihe = row_b
	root.add_child(row_b)
	row_b.add_child(_timeline_card())

# ---------------------------------------------------------------- Aufbau
var _nav: Control  # Navigationsleiste oben; wird nach jeder Planänderung neu aufgebaut

## „Ausführung“ in der Leiste ist nur klickbar, wenn der Plan gültig ist. Nach jeder Änderung neu aufbauen.
func _aktualisiere_nav() -> void:
	if _nav == null:
		return   # Plan vor dem Aufbau der Leiste
	var neu := _leiste()
	var box := _nav.get_parent()
	box.add_child(neu)
	box.move_child(neu, _nav.get_index())
	_nav.queue_free()
	_nav = neu
	var stand := Navigation.vorhaben_status()
	_stand_lbl.text = Texte.t(stand.text)
	_stand_lbl.add_theme_color_override("font_color", stand.farbe)

## Die Navigation ohne eigene Vorhaben-Zeile: die steht hier zusammen mit den Kennzahlen.
func _leiste() -> PanelContainer:
	return Navigation.leiste(main, "planung", [], -1, "", false)

## Knopf für eine Ansicht der Planung. Eingedrückt ist der Knopf der gerade sichtbaren Ansicht.
func _sicht_knopf(text: String, phasen: bool, gruppe: ButtonGroup) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = gruppe
	b.custom_minimum_size = Vector2(130, 40)
	b.button_pressed = not phasen
	b.toggled.connect(func(an: bool) -> void:
		if an:
			_zeige_phasen(phasen))
	return b

func _header() -> PanelContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_nav = _leiste()
	col.add_child(_nav)
	# Eine Zeile darunter: Vorhaben, Uhrzeit, Kennzahlen des Plans
	var werkzeuge := HBoxContainer.new()
	werkzeuge.add_theme_constant_override("separation", 16)
	_vorhaben_lbl = _l("", 13, Color(0.8, 0.84, 0.9))
	_zeige_vorhaben()
	werkzeuge.add_child(_vorhaben_lbl)
	_zeit_lbl = _l("", 14, Color(0.85, 0.88, 0.94))
	werkzeuge.add_child(_zeit_lbl)
	_status = Statuszeile.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	werkzeuge.add_child(_status)
	_stand_lbl = _l("", 13)
	werkzeuge.add_child(_stand_lbl)
	if GameData.TESTHILFEN:
		werkzeuge.add_child(UI.button(Texte.t("plan.beispiel"), _on_example, 170))
	col.add_child(werkzeuge)
	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", UI.card_style(Color(0.05, 0.07, 0.12, 0.7)))
	wrap.add_child(col)
	return wrap

## Die Karten zum Vorbereiten im Karteikasten: hinten Notizwand und Vorhaben, vorn Vorbereitung und Ausrüstung.
## Ohne jedes Wissen ist die Notizwand gewählt.
func _linke_karten() -> Einschub:
	_links = Einschub.new("plan.links", true, false)
	_links.custom_minimum_size = Vector2(LEFT_W, 0)
	_links.register.zweireihig()
	_notizwand = Notizwand.new(target)
	_notizwand.gewaehlt.connect(_zeige_notiz)
	_notizwand.gefragt.connect(_ermittle)
	_links.add("notiz", "", _rollbar(_notizwand), true)
	_links.add("vorhaben", Texte.t("plan.vorhaben"), _rollbar(_vorhaben_seite()), true)
	_links.add("vorbereitung", Texte.t("plan.vorbereitung"), _rollbar(_vorbereitung_seite()))
	_links.add("ausruestung", Texte.t("plan.ausruestung"), _rollbar(_ausruestung_seite()))
	_links.fertig("notiz" if Game.intel_level(target.id) == 0 else "vorhaben")
	_links.register.gewaehlt.connect(func(_id: String) -> void: _zeige_notiz(""))
	_links.umgeschaltet.connect(_zeige_notiz.bind(""))
	return _links

## Jede Karte rollt bei Bedarf selbst: ihre Höhe darf weder Grundriss noch Zeitplan verdrängen.
func _rollbar(seite: Control) -> ScrollContainer:
	var rollen := ScrollContainer.new()
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	seite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollen.add_child(seite)
	return rollen

func _vorhaben_seite() -> Control:
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	var photo_path := "res://assets/art/location_%s.png" % target.id
	if not ResourceLoader.exists(photo_path):
		photo_path = "res://assets/art/location_%s.jpg" % target.id
	var art: Control
	if ResourceLoader.exists(photo_path):
		var pic := TextureRect.new()
		pic.texture = load(photo_path)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# Ganzes Foto zeigen: Seitenverhältnis bleibt, nichts wird abgeschnitten
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(0, 150)
		art = pic
	else:
		var building := BuildingArt.new()
		building.map = target.map
		art = building
	info.add_child(art)
	info.add_child(_l(Texte.t(target.name), 17, Color(0.97, 0.85, 0.55)))
	_wissen_box = VBoxContainer.new()
	_wissen_box.add_theme_constant_override("separation", 4)
	info.add_child(_wissen_box)
	return info

## Was vor dem Einbruch stehen muss.
func _vorbereitung_seite() -> Control:
	_checklist = VBoxContainer.new()
	_checklist.add_theme_constant_override("separation", 4)
	return _checklist

## Womit es losgeht: Fluchtwagen, Kleidung und Werkzeug.
func _ausruestung_seite() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_car_opt = OptionButton.new()
	_car_opt.add_theme_font_size_override("font_size", 14)
	_car_opt.tooltip_text = Texte.t("plan.wagen_tip")
	_car_opt.item_selected.connect(_on_car_selected)
	col.add_child(UI.label(Texte.t("plan.fluchtwagen"), 13, Color(0.97, 0.85, 0.55)))
	col.add_child(_car_opt)
	_refresh_car_list()
	_ausruestung = Ausruestung.new(target)
	_ausruestung.geaendert.connect(_on_preview)
	col.add_child(_ausruestung)
	return col

## Rechts, über dem Grundriss, im Karteikasten wie links: Schritte, Hinweise und die gewählte Person. Zu, bis der erste Schritt geplant ist.
func _baue_einschub() -> void:
	_einschub = Einschub.new("plan.schritte", false, true)
	_einschub.register.zweireihig()
	_einschub.add("schritte", Texte.t("plan.schritte"), _schritt_seite())
	_einschub.add("hinweise", Texte.t("plan.hinweise"), _hinweis_seite())
	_person_lbl = _w("", 14)
	_person_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_einschub.add("person", Texte.t("plan.person"), _rollbar(_person_lbl), true)
	_einschub.fertig()
	_grid.add_child(_einschub)
	_einschub.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_einschub.offset_left = -EINSCHUB_W
	_einschub.umgeschaltet.connect(_weiche_einschub)
	_weiche_einschub()

## Der Grundriss rückt neben den offenen Einschub, damit nichts verdeckt ist.
func _weiche_einschub() -> void:
	_grid.verdecke_rechts(EINSCHUB_W if _einschub.ist_offen() else 0.0)

func _zeige_startetage() -> void:
	var etagen := _floor_list()
	if not etagen.is_empty():
		_on_floor(etagen[maxi(0, _etage_nach_plan(_active))])

func _center_column() -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid = GridView.new()
	_grid.backdrop = load("res://assets/art/bg_schreibtisch.webp")
	_grid.backdrop_alpha = 0.2   # im Grundriss tritt das Bild zurück, das Gebäude steht vorn
	_grid.cell_clicked.connect(_on_map_click)
	_grid.point_clicked.connect(func(f: Vector2i) -> void: _click_fine = f)
	_grid.describe = _describe
	_grid.person_clicked.connect(_on_person_click)
	_grid.stack_clicked.connect(_on_stack_click)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(_grid)
	var legend := _baue_legende()
	inner.add_child(legend)
	_grid.add_child(_plan_knoepfe(legend))
	var mid_card := _card(inner)
	mid_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(mid_card)
	return col

## Etagen, Legende, Hilfe und kurze Meldungen liegen oben links auf dem Plan: dort steht kein Gebäude.
func _plan_knoepfe(legend: Control) -> Control:
	var ecke := VBoxContainer.new()
	ecke.position = Vector2(8, 8)
	ecke.add_theme_constant_override("separation", 6)
	var etagen := HBoxContainer.new()
	# Etagen-Reiter: Klick zentriert die Etage (groß)
	_etagen_knoepfe = []
	_etage_markiert = -1
	for fl in _floor_list():
		_etagen_knoepfe.append(UI.button(Texte.t(str(fl.name)), _on_floor.bind(fl), 64))
	if not _floor_list().is_empty():
		_etagen_knoepfe.append(UI.button(Texte.t("plan.alle_etagen"), _on_alle_etagen, 64))
	for b in _etagen_knoepfe:
		etagen.add_child(b)
	ecke.add_child(etagen)
	var zeile := HBoxContainer.new()
	zeile.add_child(_legenden_knopf(legend))
	var help_btn := UI.button("?", func(): pass, 36)
	help_btn.tooltip_text = Texte.t("plan.hilfe_gesamt")
	zeile.add_child(help_btn)
	ecke.add_child(zeile)
	_intel_label = _l("", 12, Color(0.6, 0.85, 1.0))
	ecke.add_child(_intel_label)
	_meldung = _w("", 13, Color(0.97, 0.9, 0.7))  # auch wenn die Hinweise zu sind
	_meldung.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meldung.custom_minimum_size = Vector2(MELDUNG_W, 0)
	ecke.add_child(_meldung)
	return ecke

## Die Farben und Zeichen des Grundrisses, zu Beginn zugeklappt.
func _baue_legende() -> Control:
	var legend := HFlowContainer.new()
	legend.add_theme_constant_override("h_separation", 16)
	legend.add_theme_constant_override("v_separation", 2)
	for i in range(Game.team.size()):
		var tc: Dictionary = Game.team[i]
		legend.add_child(_legend_row(CREW_COL.get(tc.id, Color.WHITE), "%d = %s" % [i + 1, tc.name]))
	legend.add_child(_legend_row(Color(0.85, 0.85, 0.9), Texte.t("plan.leg_weg")))
	legend.add_child(_legend_row(Color(1.0, 0.32, 0.32), Texte.t("plan.leg_wache")))
	legend.add_child(_legend_row(Color(0.3, 0.9, 1.0), Texte.t("plan.leg_sensor")))
	legend.add_child(_legend_row(Color(0.55, 0.36, 0.2), Texte.t("plan.leg_tuer")))
	legend.add_child(_legend_row(Color(0.98, 0.8, 0.35), Texte.t("plan.leg_beute")))
	for zustand in SchlossZeichen.FARBEN:
		legend.add_child(_legend_schloss(zustand))
	legend.add_child(_legend_row(Color(1.0, 0.85, 0.2), Texte.t("plan.leg_sicht")))
	legend.add_child(_legend_row(Color(0.9, 0.9, 1.0), Texte.t("plan.leg_geraeusch")))
	legend.add_child(_legend_row(Color(1.0, 0.6, 0.25), Texte.t("plan.leg_verdacht")))
	legend.visible = false
	return legend

## Der Knopf, der die Legende auf- und zuklappt.
func _legenden_knopf(legend: Control) -> Button:
	var b := UI.button(Texte.t("plan.legende"), func() -> void: legend.visible = not legend.visible, 120)
	b.icon = UI.pfeil("oben" if legend.visible else "unten")
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.pressed.connect(func() -> void:
		b.icon = UI.pfeil("oben" if legend.visible else "unten"))
	return b


func _hinweis_seite() -> Control:
	_preview = RichTextLabel.new()
	_preview.bbcode_enabled = true
	_preview.meta_clicked.connect(_zeige_problem)
	_preview.add_theme_color_override("default_color", Color(0.85, 0.87, 0.9))
	_preview.add_theme_font_size_override("normal_font_size", _text_size)
	return _preview

## Aus den Optionen geändert: die Schriftgröße gilt sofort.
func uebernimm_einstellungen() -> void:
	_set_text_size(int(Game.settings.text_size))

func _timeline_card() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var flaeche := VBoxContainer.new()
	flaeche.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Eine Zeile: Überschrift zum Zuklappen, Abspielen, Ansicht, Ablage und Ausführen
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	_zeit_kopf = UI.kopf_knopf(Texte.t("plan.zeitplan"), flaeche, false)  # geht mit dem ersten Schritt auf
	_zeit_kopf.toggled.connect(func(_an: bool) -> void: _zeige_phasen(_kanban.visible))
	bar.add_child(_zeit_kopf)
	_baue_abspiel_leiste(bar)
	_baue_ablage(bar)
	col.add_child(bar)
	col.add_child(flaeche)
	_baue_zeitleiste(flaeche)
	# Schriftzüge der Leiste etwas kleiner, damit mehr Platz für die Personen bleibt
	_timeline_col = col
	_shrink_text(col, _text_size)
	var card := _card(col)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return card

# Abspielen, Tempo, Zurücknehmen, Ansicht und Zeitschieber in der oberen Leiste.
func _baue_abspiel_leiste(bar: HBoxContainer) -> void:
	_play_btn = UI.button(Texte.t("plan.abspielen"), _on_play, 130)
	_play_btn.tooltip_text = Texte.t("plan.play_tip")
	bar.add_child(_play_btn)
	# Vorschau als Symbol neben dem Abspielen: spielt den ganzen Einbruch ab, das Wort braucht er nicht
	_speed_btn = UI.dropdown(["1x", "2x", "4x", "8x"], 1, _on_speed_pick)
	bar.add_child(_speed_btn)
	# Letzte Aktion zurücknehmen: dort, wo die Aktionen auch bearbeitet werden (Original: Escape = RemLastAction)
	var undo_btn := UI.button(Texte.t("plan.letzte_zurueck"), _undo, 170)
	undo_btn.tooltip_text = Texte.t("plan.undo_tip")
	bar.add_child(undo_btn)
	# Zwei Ansichten nebeneinander: Zeitleiste (Hauptansicht) oder Phasen; die gewählte ist eingedrückt
	var sicht := ButtonGroup.new()
	_zeit_btn = _sicht_knopf(Texte.t("plan.sicht_zeitleiste"), false, sicht)
	bar.add_child(_zeit_btn)
	_phasen_btn = _sicht_knopf(Texte.t("plan.sicht_phasen"), true, sicht)
	bar.add_child(_phasen_btn)
	_slider = HSlider.new()
	_slider.min_value = 0.0
	_slider.max_value = 120.0
	_slider.step = 0.1
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.value_changed.connect(_on_slider)
	bar.add_child(_slider)
	_time_lbl = _l("00:00 / 00:00", 13, Color(0.9, 0.9, 0.95))
	bar.add_child(_time_lbl)

# Speichern und Laden stecken hinter einem Knopf, daneben das Ausführen
func _baue_ablage(bar: HBoxContainer) -> void:
	_ablage = PopupPanel.new()
	_ablage.add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.16)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(320, 0)
	_ablage.add_child(v)
	_plan_name = LineEdit.new()
	_plan_name.placeholder_text = Texte.t("plan.name")
	v.add_child(_plan_name)
	var save_btn := UI.button(Texte.t("plan.speichern"), func() -> void:
		_ablage.hide()  # die Warnung beim Speichern braucht das Fenster für sich
		_save_plan())
	save_btn.tooltip_text = Texte.t("plan.save_tip")
	v.add_child(save_btn)
	_saved_opt = OptionButton.new()
	v.add_child(_saved_opt)
	var load_btn := UI.button(Texte.t("plan.laden"), func() -> void:
		_ablage.hide()
		_load_plan())
	load_btn.tooltip_text = Texte.t("plan.load_tip")
	v.add_child(load_btn)
	add_child(_ablage)
	_refresh_saved_list()
	bar.add_child(UI.button(Texte.t("plan.ablage"), func() -> void: _ablage.popup_centered(), 190))
	var run_btn := UI.primary(Texte.t("plan.ausfuehren"), ausfuehren, 150)
	run_btn.tooltip_text = Texte.t("plan.ausfuehren_tip")
	bar.add_child(run_btn)

# Zeitleiste und Kanban-Ansicht.
func _baue_zeitleiste(col: VBoxContainer) -> void:
	_gantt = Gantt.new()
	_gantt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gantt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gantt.seek.connect(_seek)
	_gantt.dropped.connect(_on_dropped)
	_gantt.bar_clicked.connect(_select_step)
	_gantt.person_clicked.connect(_on_name)
	_gantt.person_tip = _person_tip
	_grid.step_clicked.connect(_select_step)
	_grid.step_hovered.connect(_hervorheben)
	col.add_child(_gantt)
	# Kanban: dieselben Schritte als Spalten nach Phase. Umschalter in der Leiste, die Zeitleiste bleibt die Hauptansicht.
	_kanban = HBoxContainer.new()
	_kanban.add_theme_constant_override("separation", 8)
	_kanban.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_kanban.visible = false
	col.add_child(_kanban)
	_gantt.tooltip_text = Texte.t("plan.gantt_tip")  # ohne Tooltip-Text fragt Godot _get_tooltip nicht ab

## Schritte der gewählten Person; „Bearbeiten“ öffnet den gewählten Schritt.
func _schritt_seite() -> Control:
	var seite := VBoxContainer.new()
	_liste = Schrittliste.new()
	_liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_liste.schritt_geklickt.connect(func(i: int) -> void: _select_step(_active, i))
	_liste.bearbeiten_gedrueckt.connect(func() -> void: _open_editor(str(_sel.get("id", "")), int(_sel.get("i", -1))))
	_detail_btn = _liste.knopf
	seite.add_child(_liste)
	return seite
