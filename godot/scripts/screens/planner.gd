extends PlannerAktion
## Planungsphase: großer Grundriss in der Mitte, Team und Ablauf rechts,
## Vorhaben und Aktionen links, Zeitplan unten. Aktionen per Drag & Drop.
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
	# Layout: Ort, Vorbereitung und Hinweise links; Grundriss rechts davon
	var left := _left_column()
	left.add_child(_hinweis_fold())
	_links = left
	_breite_links()
	row_a.add_child(_rollbar(left))
	row_a.add_child(_center_column())  # Grundriss in der Mitte
	row_a.add_child(_schritt_spalte())  # rechts die Schritte der gewählten Person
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
	var neu := Navigation.leiste(main, "planung")
	var box := _nav.get_parent()
	box.add_child(neu)
	box.move_child(neu, _nav.get_index())
	_nav.queue_free()
	_nav = neu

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
	_nav = Navigation.leiste(main, "planung")
	col.add_child(_nav)
	# Planungswerkzeuge in einer zweiten Zeile, die Navigation bleibt oben gleich
	var werkzeuge := HBoxContainer.new()
	werkzeuge.add_theme_constant_override("separation", 12)
	werkzeuge.add_child(_l(Texte.t("plan.titel"), 15, Color(0.62, 0.7, 0.8)))
	_zeit_lbl = _l("", 15, Color(0.85, 0.88, 0.94))
	werkzeuge.add_child(_zeit_lbl)
	_status = Statuszeile.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	werkzeuge.add_child(_status)
	if GameData.TESTHILFEN:
		werkzeuge.add_child(UI.button(Texte.t("plan.beispiel"), _on_example, 170))
	werkzeuge.add_child(_schrift_zeile())
	col.add_child(werkzeuge)
	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", UI.card_style(Color(0.05, 0.07, 0.12, 0.7)))
	wrap.add_child(col)
	return wrap

## Ein Bereich der linken Spalte.
func _bereich(id: String, titel: String, inhalt: Control, sonst_offen: bool) -> PanelContainer:
	var f := UI.klappbar("plan." + id, titel, inhalt, sonst_offen)
	var kopf := UI.kopf_von(f)
	_bereiche.append(kopf)
	kopf.toggled.connect(func(_an: bool) -> void: _breite_links())
	return f

## Ist links alles zugeklappt, bekommt der Grundriss auch die Breite.
func _breite_links() -> void:
	if _links == null:
		return
	var offen := _bereiche.any(func(k: Button) -> bool: return k.button_pressed)
	_links.custom_minimum_size.x = LEFT_W if offen else LEFT_ZU_W

## Die linke Spalte rollt bei Bedarf selbst: ihre Höhe darf weder Grundriss noch Zeitplan verdrängen.
func _rollbar(spalte: Control) -> ScrollContainer:
	var rollen := ScrollContainer.new()
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spalte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollen.add_child(spalte)
	return rollen

func _left_column() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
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
	# Ohne jedes Wissen beginnt die Planung bei den offenen Fragen, sonst beim Vorhaben
	var ahnungslos := Game.intel_level(target.id) == 0
	col.add_child(_bereich("vorhaben", Texte.t("plan.vorhaben"), info, not ahnungslos))
	_notizwand = Notizwand.new(target)
	_notizwand.gewaehlt.connect(_zeige_notiz)
	_notizwand.gefragt.connect(_ermittle)
	var wand := _bereich("notiz", "", _notizwand, ahnungslos)
	_notiz_kopf = _bereiche.back()
	_notiz_kopf.toggled.connect(func(_an: bool) -> void: _zeige_notiz(""))
	col.add_child(wand)
	_checklist = VBoxContainer.new()
	_checklist.add_theme_constant_override("separation", 4)
	col.add_child(_bereich("vorbereitung", Texte.t("plan.vorbereitung"), _checklist, false))
	return col

func _center_column() -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	head.add_child(_l(Texte.t("plan.grundriss") if _floor_list().is_empty() else Texte.t("plan.grundriss_etagen"), 13, Color(0.97, 0.85, 0.55)))
	# Etagen-Reiter: Klick zentriert die Etage (groß)
	_etagen_knoepfe = []
	_etage_markiert = -1
	for fl in _floor_list():
		_etagen_knoepfe.append(UI.button(Texte.t(str(fl.name)), _on_floor.bind(fl), 64))
	if not _floor_list().is_empty():
		_etagen_knoepfe.append(UI.button(Texte.t("plan.alle_etagen"), _on_alle_etagen, 64))
	for b in _etagen_knoepfe:
		head.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_intel_label = _l("", 12, Color(0.6, 0.85, 1.0))
	_intel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_intel_label)
	inner.add_child(head)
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
	inner.add_child(legend)
	head.add_child(_legenden_knopf(legend))
	var help_btn := UI.button("?", func(): pass, 36)
	help_btn.tooltip_text = Texte.t("plan.hilfe_gesamt")
	head.add_child(help_btn)
	var mid_card := _card(inner)
	mid_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(mid_card)
	return col

## Hinweise: Warnungen und Fehler bleiben immer sichtbar neben dem Grundriss, darüber die letzte Meldung
func _legenden_knopf(legend: Control) -> Button:
	var b := UI.button(Texte.t("plan.legende"), func() -> void: legend.visible = not legend.visible, 120)
	b.icon = UI.pfeil("oben" if legend.visible else "unten")
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.pressed.connect(func() -> void:
		b.icon = UI.pfeil("oben" if legend.visible else "unten"))
	return b


func _hinweis_fold() -> Control:
	_preview = RichTextLabel.new()
	_preview.bbcode_enabled = true
	_preview.meta_clicked.connect(_zeige_problem)
	_preview.add_theme_color_override("default_color", Color(0.85, 0.87, 0.9))
	_preview.add_theme_font_size_override("normal_font_size", _text_size)
	_preview.custom_minimum_size = Vector2(LEFT_W - 30, 60)  # wächst mit dem Platz, drängt aber die Zeitleiste nicht hinaus
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var fold := _bereich("hinweise", Texte.t("plan.hinweise"), _preview, true)
	fold.size_flags_vertical = Control.SIZE_EXPAND_FILL  # nutzt den restlichen Platz links
	UI.weicht(fold, fold)
	return fold

## Schriftgröße: A− und A+ in der Werkzeugzeile, Mindestwert TEXT_MIN
func _schrift_zeile() -> Control:
	var size_row := HBoxContainer.new()
	size_row.add_theme_constant_override("separation", 6)
	size_row.add_child(_l(Texte.t("plan.schrift"), 12, Color(0.85, 0.85, 0.9)))
	size_row.add_child(UI.button("A−", func() -> void: _set_text_size(_text_size - 1), 36))
	_text_lbl = _l(str(_text_size), 12, Color(0.85, 0.85, 0.9))
	size_row.add_child(_text_lbl)
	size_row.add_child(UI.button("A+", func() -> void: _set_text_size(_text_size + 1), 36))
	return size_row

func _timeline_card() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	_baue_abspiel_leiste(bar)
	col.add_child(bar)
	_baue_speicher_leiste(bar)
	_refresh_saved_list()
	_baue_zeitleiste(col)
	# Schriftzüge der Leiste etwas kleiner, damit mehr Platz für die Personen bleibt
	_timeline_col = col
	_shrink_text(col, _text_size)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var card := UI.klappbar("plan.zeitplan", Texte.t("plan.zeitplan"), col)
	_zeit_kopf = UI.kopf_von(card)
	_zeit_kopf.toggled.connect(func(_an: bool) -> void: _zeige_phasen(_kanban.visible))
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
	bar.add_child(_l(Texte.t("plan.sicht"), 13, Color(0.62, 0.7, 0.8)))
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

# Speichern und Laden in derselben Zeile wie die Abspielsteuerung: die Zeitleiste bekommt die volle Höhe
func _baue_speicher_leiste(bar: HBoxContainer) -> void:
	bar.add_child(_vsep())
	_plan_name = LineEdit.new()
	_plan_name.placeholder_text = Texte.t("plan.name")
	_plan_name.custom_minimum_size = Vector2(150, 0)
	bar.add_child(_plan_name)
	var save_btn := UI.button(Texte.t("plan.speichern"), _save_plan, 110)
	save_btn.tooltip_text = Texte.t("plan.save_tip")
	bar.add_child(save_btn)
	_saved_opt = OptionButton.new()
	_saved_opt.custom_minimum_size = Vector2(150, 0)
	bar.add_child(_saved_opt)
	_car_opt = OptionButton.new()
	_car_opt.custom_minimum_size = Vector2(150, 0)
	_car_opt.tooltip_text = Texte.t("plan.wagen_tip")
	_car_opt.item_selected.connect(_on_car_selected)
	bar.add_child(_car_opt)
	_refresh_car_list()
	var load_btn := UI.button(Texte.t("plan.laden"), _load_plan, 80)
	load_btn.tooltip_text = Texte.t("plan.load_tip")
	bar.add_child(load_btn)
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
func _schritt_spalte() -> Control:
	_liste = Schrittliste.new()
	_liste.schritt_geklickt.connect(func(i: int) -> void: _select_step(_active, i))
	_liste.bearbeiten_gedrueckt.connect(func() -> void: _open_editor(str(_sel.get("id", "")), int(_sel.get("i", -1))))
	_detail_btn = _liste.knopf
	return _liste

func _vsep() -> Control:
	var v := ColorRect.new()
	v.color = Color(0.4, 0.45, 0.55, 0.6)
	v.custom_minimum_size = Vector2(1, 26)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return v


