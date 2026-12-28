extends Control
## Organisation: Team zusammenstellen. Links die Personen (nur diese Liste scrollt),
## rechts der Bedarf des Ziels mit Abdeckung durch das Team, darunter der Einkauf.
## Weiter nur mit mindestens einem Einbrecher und einem Fahrer.

const MAX_TEAM := 4
const MAX_BURGLARS := 3
const MAX_DRIVERS := 2
const SKILL_NAMES := {"TECH": "skill.technik", "FORCE": "skill.kampf", "ELECTRONICS": "skill.elektronik", "FAHREN": "skill.fahren"}

var main: Node
var args: Dictionary = {}

var _selected := {}
var _burgle := {}  # Fahrer, die zusätzlich einbrechen (Rolle „Einbrecher“)
var _gear_pick := {}
var _people_box: VBoxContainer
var _besitz_box: VBoxContainer
var _besitz_block: Control  # der Rahmen um den Besitz
var _mitte: Control
var _mitte_bereiche := {}  # Titel -> Kopfzeile der Klappbereiche in der Mitte
var _shop_hint: Label
var _cover_box: VBoxContainer
var _cost_label: Label
var _summary: Label
var _nav: Control  # Navigationsleiste oben; zeigt die Live-Auswahl im Team
var _msg: Label
## Schrift: A− und A+ skalieren alle Texte dieses Bildschirms um denselben Faktor
var _text_size := 13
var _text_basis := 13   # Schriftgröße aus den Einstellungen; Faktor = _text_size / _text_basis
var _text_lbl: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_baue_hintergrund()
	_lade_auswahl()

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.margin(root, 14))

	_baue_kopf(root)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)
	_baue_personen_spalte(cols)
	_baue_mitte(cols)

	_msg = _l("", 14, Color(1, 0.6, 0.5))
	root.add_child(_msg)
	_baue_fuss(root)

	_build_people()
	_build_shop()
	_refresh_summary()

func _baue_hintergrund() -> void:
	var base := ColorRect.new()
	base.color = Color(0.06, 0.08, 0.11)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	# Pinnwand über die ganze Fläche, schwach: die Menüs liegen davor und bleiben lesbar
	var bg := UI.backdrop("res://assets/art/bg_pinnwand.webp")
	bg.modulate = Color(1, 1, 1, 0.3)
	add_child(bg)

# Auswahl aus dem Spielzustand übernehmen (oder neu anlegen). Die Dictionaries werden geteilt,
# damit jede Änderung sofort im Spielzustand steht und beim Zurückkehren erhalten bleibt.
func _lade_auswahl() -> void:
	if Game.org_selected.is_empty():
		for c in GameData.CREW:
			Game.org_selected[c.id] = false
			Game.org_burgle[c.id] = false
			Game.org_gear_pick[c.id] = []
	_selected = Game.org_selected
	_burgle = Game.org_burgle
	_gear_pick = Game.org_gear_pick

# Navigation, Titel, Textgröße, Ziel- und Kostenzeile oben.
func _baue_kopf(root: VBoxContainer) -> void:
	_nav = Navigation.leiste(main, "organisation", [], _selected_ids(false).size())
	root.add_child(_nav)
	_text_basis = clampi(int(Game.settings.text_size), PlannerDaten.TEXT_MIN, PlannerDaten.TEXT_MAX)
	_text_size = _text_basis
	var titel := HBoxContainer.new()
	titel.add_child(_l(Texte.t("org.titel"), 24, Color(0.95, 0.8, 0.4)))
	var titel_abstand := Control.new()
	titel_abstand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titel.add_child(titel_abstand)
	titel.add_child(_schrift_zeile())
	root.add_child(titel)
	var zeilen := VBoxContainer.new()
	var uebersicht := UI.klappbar("org.uebersicht", Texte.t("org.uebersicht"), zeilen)
	root.add_child(uebersicht)
	zeilen.add_child(_l(Texte.t("org.ziel_zeile") % [Texte.t(GameData.TARGETS[Game.target_id].name), Game.stufe_of(Game.target_id), _fmt(Game.money)], 14, Color(0.8, 0.85, 0.92)))
	_summary = _l("", 14, Color(0.85, 0.9, 0.95))
	zeilen.add_child(_summary)
	# Kosten direkt unter der Teamzeile, damit Team und Preis zusammen oben stehen
	_cost_label = _l("", 14, Color(0.85, 0.9, 0.95))
	zeilen.add_child(_cost_label)

# Links: Personen. Nur diese Liste scrollt.
func _baue_personen_spalte(cols: HBoxContainer) -> void:
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)  # gleiche Höhe wie die Kopfzeile der Mitte
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.6  # Personen etwas schmaler, die Mitte etwas breiter
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_people_box = VBoxContainer.new()
	_people_box.add_theme_constant_override("separation", 8)
	_people_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_people_box)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var personen := UI.klappbar("org.personen", Texte.t("org.personen"), left)
	personen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	personen.size_flags_stretch_ratio = left.size_flags_stretch_ratio
	personen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(personen)
	UI.weicht(personen, personen, true)

# Mitte: drei Blöcke untereinander, gleich hoch verteilt. Feste Breite, scrollt nicht.
func _baue_mitte(cols: HBoxContainer) -> void:
	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(440, 0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 8)
	# Kopfzeilen wie links (Überschrift und Zeile darunter): so beginnen die Blöcke auf gleicher Höhe wie die Personenkarten
	var mid_kopf := VBoxContainer.new()
	mid_kopf.add_theme_constant_override("separation", 0)
	mid_kopf.add_child(_kopf(Texte.t("org.mitte_titel"), 12, Color(0.89, 0.71, 0.35)))
	mid_kopf.add_child(_kopf(Texte.t("org.mitte_zeile"), 12, Color(0.65, 0.7, 0.78)))
	mid.add_child(mid_kopf)
	_cover_box = VBoxContainer.new()
	_cover_box.add_theme_constant_override("separation", 6)
	var bedarf := UI.klappbar("org.bedarf", Texte.t("org.bedarf"), _cover_box)
	_fett_knopf(bedarf.get_child(0).get_child(0))
	var bedarf_block := _block(_scroll_col(bedarf))
	mid.add_child(bedarf_block)
	UI.weicht(bedarf, bedarf_block)
	# Einkauf-Hinweis: wo die Ausrüstung herkommt, zwischen Bedarf und Besitz
	_shop_hint = _l("", 12, Color(0.85, 0.88, 0.94))
	_shop_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ausruestung := _shop_fold(Texte.t("org.ausruestung"), _shop_hint)
	var ausruestung_block := _block(_card(ausruestung))
	mid.add_child(ausruestung_block)
	UI.weicht(ausruestung, ausruestung_block)
	# Besitz: was das Team schon hat
	_besitz_box = VBoxContainer.new()
	_besitz_box.add_theme_constant_override("separation", 3)
	_besitz_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_besitz_block = _block(_card(_besitz_box))
	mid.add_child(_besitz_block)
	cols.add_child(mid)
	_mitte = mid
	_folgt_breite("bedarf", bedarf)
	_folgt_breite("ausruestung", ausruestung)

# Unterste Leiste: Beispiel (nur mit Testhilfen) und Bestätigen.
func _baue_fuss(root: VBoxContainer) -> void:
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	root.add_child(bottom)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(sp)
	if GameData.TESTHILFEN:
		bottom.add_child(UI.button(Texte.t("org.beispiel"), _on_example, 230))
	bottom.add_child(UI.primary(Texte.t("org.bestaetigen"), _on_confirm, 270))


# ---------------------------------------------------------------- Personen

func _build_people() -> void:
	for c in _people_box.get_children():
		c.queue_free()
	var ordered: Array = []
	for c in _people():
		if c.get("driver", false):
			ordered.append(c)
	for c in _people():
		if not c.get("driver", false):
			ordered.append(c)
	var last_group := ""
	for c in ordered:
		var is_driver: bool = c.get("driver", false)
		var group := Texte.t("org.grp_fahrer") if is_driver else Texte.t("org.grp_einbrecher")
		if group != last_group:
			_people_box.add_child(_kopf(group, 12, Color(0.89, 0.71, 0.35)))
			last_group = group
		_people_box.add_child(_person_card(c, is_driver))


## Alle Personen mit ihren aktuellen Fähigkeiten (wachsen mit Erfolgen).
func _people() -> Array:
	var out: Array = []
	for c in GameData.CREW:
		var d: Dictionary = c.duplicate(true)
		d.skills = Game.skills_of(c.id)
		out.append(d)
	return out


func _person_card(c: Dictionary, is_driver: bool) -> PanelContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_name_spalte(c, is_driver))
	_fuege_portrait_hinzu(row, c.id)
	row.add_child(_faehigkeiten_spalte(c))
	_kleidung_zeile(row, c)
	# Restbreite rechts bleibt frei
	var rest := Control.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rest)
	return _card(row)

# Links: Name, Rolle, Honorar und Auswahl als Fahrer mit Einbruch
func _name_spalte(c: Dictionary, is_driver: bool) -> VBoxContainer:
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	left.custom_minimum_size = Vector2(230, 0)
	var gesperrt := Game.in_haft(c.id)
	if gesperrt:
		_selected[c.id] = false
		_burgle[c.id] = false
	var nb := _choice("%s   %s" % [c.name, Texte.t(c.role)], _selected[c.id], _on_toggle.bind(c.id), 16)
	nb.tooltip_text = Texte.t("org.auswahl_tip")
	nb.disabled = gesperrt
	left.add_child(nb)
	if gesperrt:
		left.add_child(_l(Texte.t("haft.bis") % int(Game.haft[c.id]), 13, Color(1, 0.55, 0.45)))
	left.add_child(_l(Texte.t("org.honorar") % _fmt(int(c.fee)), 12, Color(0.65, 0.7, 0.78)))
	if is_driver:
		var bb := _choice(Texte.t("org.auch_einbrechen"), _burgle[c.id], _on_burgle_toggle.bind(c.id), 13)
		bb.disabled = not _selected[c.id]
		bb.tooltip_text = Texte.t("org.fahrer_tip")
		left.add_child(bb)
	return left

# Porträt der Person in der Mitte der Karte (zwischen Name und Fähigkeiten), wenn es ein Bild gibt
func _fuege_portrait_hinzu(row: HBoxContainer, id: String) -> void:
	var pp := GameData.portrait_path(id)
	if pp == "" or not ResourceLoader.exists(pp):
		return
	var ptr := TextureRect.new()
	ptr.texture = load(pp)
	ptr.custom_minimum_size = Vector2(72, 90)
	ptr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ptr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ptr)

# Rechts: Fähigkeiten in Prozent mit Balken, untereinander
func _faehigkeiten_spalte(c: Dictionary) -> VBoxContainer:
	var skills := VBoxContainer.new()
	skills.add_theme_constant_override("separation", 3)
	skills.custom_minimum_size = Vector2(230, 0)
	for k in c.skills:
		var sr := _skill_row(Texte.t(SKILL_NAMES.get(k, k)), int(c.skills[k]))
		sr.tooltip_text = Texte.t(GameData.SKILL_INFO.get(k, ""))
		skills.add_child(sr)
	return skills

# Kleidung direkt rechts neben den Fähigkeiten: Auswahlknopf, daneben dauerhaft die gewählten Stücke
func _kleidung_zeile(row: HBoxContainer, c: Dictionary) -> void:
	var items: Array = []
	for gid in GameData.GEAR:
		if gid != "none" and Game.gear_owned.has(gid):
			items.append([Texte.t(GameData.GEAR[gid].name), gid])
	if items.is_empty():
		row.add_child(_l(Texte.t("org.kleidung_keine"), 12, Color(0.55, 0.6, 0.66)))
		return
	# Knopf „Kleidung:“ mit der Auswahl daneben, untereinander, eines pro Zeile
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 2)
	var menu := UI.multi_menu(Texte.t("org.kleidung_waehlen"), items, _gear_pick[c.id], func(gid: String, on: bool) -> void:
		_on_gear_toggle(on, c.id, gid)
		_zeige_gewaehlt(liste, c.id), Texte.t("org.kleidung_aktiv"))
	menu.size_flags_horizontal = Control.SIZE_FILL
	menu.custom_minimum_size = Vector2(170, 0)
	row.add_child(menu)
	row.add_child(liste)
	_zeige_gewaehlt(liste, c.id)


func _skill_row(label: String, value: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var name_lbl := _l(label, 12, Color(0.78, 0.82, 0.88))
	name_lbl.custom_minimum_size = Vector2(78, 0)
	h.add_child(name_lbl)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(110, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	var pct := _l("%d %%" % value, 12, Color(0.95, 0.9, 0.8))
	pct.custom_minimum_size = Vector2(44, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(pct)
	return h


# ---------------------------------------------------------------- Bedarf und Abdeckung

func _team_best(skill: String) -> int:
	## Bester Wert im ausgewählten Team für diese Fähigkeit.
	var best := 0
	for c in _people():
		if not _selected[c.id]:
			continue
		if c.skills.has(skill):
			best = maxi(best, int(c.skills.get(skill, 0)))
	return best


func _refresh_cover() -> void:
	for c in _cover_box.get_children():
		c.queue_free()
	var bedarf: Dictionary = GameData.bedarf_now(Game.stufe_of(Game.target_id), Game.target_id)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	for head in [Texte.t("org.faehigkeit"), Texte.t("org.bedarf_kopf"), Texte.t("org.team_kopf"), Texte.t("org.status")]:
		grid.add_child(_l(head.to_upper(), 11, Color(0.89, 0.71, 0.35)))
	for skill in bedarf:
		var need: int = bedarf[skill].wert
		var have := _team_best(skill)
		var ok := have >= need
		var name_lbl := _l(Texte.t(SKILL_NAMES.get(skill, skill)), 14, Color(0.95, 0.93, 0.88))
		name_lbl.tooltip_text = Texte.t(bedarf[skill].grund)
		grid.add_child(name_lbl)
		grid.add_child(_l("%d %%" % need, 14, Color(0.85, 0.9, 0.95)))
		grid.add_child(_l("%d %%" % have, 14, Color(0.6, 0.95, 0.65) if ok else Color(1, 0.6, 0.5)))
		if ok:
			grid.add_child(_l(Texte.t("org.gedeckt"), 14, Color(0.45, 0.95, 0.55)))
		else:
			grid.add_child(_l("✗ −%d %%" % (need - have), 14, Color(1, 0.5, 0.45)))
		grid.get_child(grid.get_child_count() - 1).tooltip_text = Texte.t(bedarf[skill].grund)
	_cover_box.add_child(grid)


# ---------------------------------------------------------------- Einkauf

var _shop_open := {}  # Titel -> zuletzt gewählter Zustand, bleibt beim Neuaufbau erhalten


func _shop_fold(title: String, content: Control) -> PanelContainer:
	var is_open: bool = _shop_open.get(title, true)   # Besitz ist standardmäßig ausgeklappt
	var f := UI.fold(title, content, is_open)
	var head: Button = f.get_child(0).get_child(0)
	_fett_knopf(head)
	head.toggled.connect(func(on: bool): _shop_open[title] = on)
	return f


func _build_shop() -> void:
	for c in _besitz_box.get_children():
		c.queue_free()
	_shop_hint.text = Texte.t("org.shop_hint")
	var owned := VBoxContainer.new()
	owned.add_theme_constant_override("separation", 3)
	var tnames: Array = []
	for tid in GameData.TOOLS:
		if Game.tools_owned.has(tid):
			tnames.append(Texte.t(GameData.TOOLS[tid].name))
	owned.add_child(_w(Texte.t("org.werkzeug_zeile") % (", ".join(tnames) if not tnames.is_empty() else Texte.t("keines")), 14))
	var gnames: Array = []
	for gid in GameData.GEAR:
		if gid != "none" and Game.gear_owned.has(gid):
			gnames.append(Texte.t(GameData.GEAR[gid].name))
	owned.add_child(_w(Texte.t("org.kleidung_liste") % (", ".join(gnames) if not gnames.is_empty() else Texte.t("journal.beute_keine")), 14))
	if Game.car_id == "":
		owned.add_child(_w(Texte.t("org.fluchtwagen_keiner"), 14))
	else:
		var car := GameData.car_now(Game.car_id, 85.0)
		var how := Texte.t("org.gemietet") % _fmt(int(car.rent)) if Game.car_id == "limo" else Texte.t("org.gekauft")
		owned.add_child(_w(Texte.t("org.fluchtwagen_info") % [Texte.t(car.name), how], 14))
	var besitz := _shop_fold(Texte.t("org.besitz"), owned)
	besitz.size_flags_vertical = Control.SIZE_EXPAND_FILL  # füllt den Kasten bis unten aus
	_besitz_box.add_child(besitz)
	UI.weicht(besitz, besitz)
	_besitz_block.size_flags_vertical = Control.SIZE_EXPAND_FILL  # Ausgangswert vor dem Zuklappen
	UI.weicht(besitz, _besitz_block)
	_folgt_breite("besitz", besitz)


## Wer das Werkzeug benutzen kann (wie im Original: Fähigkeit und Mindeststufe).
func _use_text(t: Dictionary) -> String:
	if str(t.get("ability", "")) == "":
		return Texte.t("org.jeder_kann")
	return "%s ab %d %%" % [Texte.t(str(t.ability)), int(t.min)]


# ---------------------------------------------------------------- Auswahl

## Fahrer: ausgewählte Fahrer. Einbrecher: ausgewählte Einbrecher plus Fahrer, die zusätzlich einbrechen.
func _selected_ids(driver: bool) -> Array:
	var out: Array = []
	for c in GameData.CREW:
		if not _selected[c.id]:
			continue
		var is_d: bool = c.get("driver", false)
		if driver and is_d:
			out.append(c.id)
		if not driver and (not is_d or _burgle[c.id]):
			out.append(c.id)
	return out


func _team_count() -> int:
	var n := 0
	for c in GameData.CREW:
		if _selected[c.id]:
			n += 1
	return n


func _cost() -> int:
	var total := int(GameData.car_now(Game.car_id, 85.0).rent)  # Miete (gekaufte Wagen kosten nichts extra)
	for c in GameData.CREW:
		if _selected[c.id]:
			total += int(c.fee)
	return total


## Baut die Navigationsleiste mit der Live-Anzahl neu auf, damit „Team: N“ dem Angeklickten entspricht.
func _baue_kopfzeile(team_zahl: int) -> void:
	if _nav == null:
		return
	var neu := Navigation.leiste(main, "organisation", [], team_zahl)
	var eltern := _nav.get_parent()
	eltern.add_child(neu)
	eltern.move_child(neu, _nav.get_index())
	_nav.queue_free()
	_nav = neu


## Überschriften: fett und zwei Stufen größer als die Schrift der Zeilen
const KOPF_PLUS := 2
static var _fett_schrift: Font


static func _fett() -> Font:
	if _fett_schrift == null:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 0.8
		_fett_schrift = f
	return _fett_schrift


func _kopf(text: String, size: int, col: Color) -> Label:
	var lbl := _l(text, size + KOPF_PLUS, col)
	lbl.add_theme_font_override("font", _fett())
	return lbl


func _fett_knopf(b: Button) -> void:
	b.add_theme_font_override("font", _fett())
	b.add_theme_font_size_override("font_size", b.get_theme_font_size("font_size") + KOPF_PLUS)


## Die gewählte Kleidung einer Person, je Stück eine Zeile
func _zeige_gewaehlt(liste: VBoxContainer, id: String) -> void:
	for k in liste.get_children():
		k.queue_free()
	for gid in _gear_pick[id]:
		liste.add_child(_l(Texte.t(GameData.GEAR[gid].name), 12, Color(0.85, 0.9, 0.95)))


## Regler für die Schriftgröße (wie im Planer): Schrift, A−, Wert, A+
func _schrift_zeile() -> HBoxContainer:
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 6)
	zeile.add_child(_l(Texte.t("plan.schrift"), 12, Color(0.85, 0.85, 0.9)))
	zeile.add_child(UI.button("A−", func() -> void: _set_text_size(_text_size - 1), 36))
	_text_lbl = _l(str(_text_size), 12, Color(0.85, 0.85, 0.9))
	zeile.add_child(_text_lbl)
	zeile.add_child(UI.button("A+", func() -> void: _set_text_size(_text_size + 1), 36))
	return zeile


func _set_text_size(v: int) -> void:
	_text_size = clampi(v, PlannerDaten.TEXT_MIN, PlannerDaten.TEXT_MAX)
	_text_lbl.text = str(_text_size)
	_skaliere(self)


## Setzt jede Schrift auf den Grundwert mal Faktor. Der Grundwert wird beim ersten Mal gemerkt,
## damit sich die Größen nicht aufschaukeln, wenn der Regler mehrmals bewegt wird.
func _skaliere(node: Node) -> void:
	var faktor := float(_text_size) / float(_text_basis)
	for c in node.get_children():
		if c is Label or c is Button:
			if not c.has_meta("schrift_basis"):
				c.set_meta("schrift_basis", c.get_theme_font_size("font_size"))
			c.add_theme_font_size_override("font_size", roundi(float(c.get_meta("schrift_basis")) * faktor))
		_skaliere(c)


func _refresh_summary() -> void:
	var b := _selected_ids(false).size()
	var d := _selected_ids(true).size()
	_baue_kopfzeile(b)
	var missing := ""
	if b < 1 and d < 1:
		missing = Texte.t("org.fehlt_beide")
	elif b < 1:
		missing = Texte.t("org.fehlt_einbrecher")
	elif d < 1:
		missing = Texte.t("org.fehlt_fahrer")
	_summary.text = Texte.t("org.team_zeile") % [b, d, Texte.t("org.bereit") if missing == "" else Texte.t("org.es_fehlt") % missing]
	var kosten := _cost()
	var geld := Game.geldhinweis(kosten)
	_cost_label.text = Texte.t("org.kosten") % _fmt(kosten) + ("\n" + geld if geld != "" else "")
	_refresh_cover()
	_build_shop()
	_skaliere(self)


func _on_toggle(pressed: bool, id: String) -> void:
	var is_driver: bool = _crew_by_id(id).get("driver", false)
	if pressed:
		if _team_count() >= MAX_TEAM:
			_msg.text = Texte.t("org.zu_viele") % MAX_TEAM
			_build_people()
			_refresh_summary()
			return
		if is_driver and _selected_ids(true).size() >= MAX_DRIVERS:
			_msg.text = Texte.t("org.hoechstens_fahrer") % MAX_DRIVERS
			_build_people()
			_refresh_summary()
			return
		if not is_driver and _selected_ids(false).size() >= MAX_BURGLARS:
			_msg.text = Texte.t("org.hoechstens_einbrecher") % MAX_BURGLARS
			_build_people()
			_refresh_summary()
			return
	_selected[id] = pressed
	_msg.text = ""
	_build_people()
	_refresh_summary()


func _on_burgle_toggle(pressed: bool, id: String) -> void:
	if pressed and _selected_ids(false).size() >= MAX_BURGLARS:
		_msg.text = Texte.t("org.hoechstens_einbrecher") % MAX_BURGLARS
		_build_people()
		return
	_burgle[id] = pressed
	_msg.text = ""
	_build_people()
	_refresh_summary()


## Das Kleidungsmenü ruft (Kleidungs-ID, angehakt) auf; hier wird die Person ergänzt.
func _on_gear_toggle(pressed: bool, id: String, gid: String) -> void:
	var lst: Array = _gear_pick[id]
	if pressed and not lst.has(gid):
		lst.append(gid)
	if not pressed:
		lst.erase(gid)
	_gear_pick[id] = lst


func _crew_by_id(id: String) -> Dictionary:
	for c in _people():
		if c.id == id:
			return c
	return {}


## Auswahlfeld als Schaltfläche mit ☑ / ☐.
func _choice(text: String, pressed: bool, cb: Callable, size := 15) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = pressed
	b.text = ("☑  " if pressed else "☐  ") + text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.toggled.connect(func(on: bool):
		b.text = ("☑  " if on else "☐  ") + text
		cb.call(on))
	return b


# ---------------------------------------------------------------- Einkauf


## Blockierende Warnung: zeigt die Meldung unten und als Hinweis, den man wegklicken muss.
func _warnen(schluessel: String) -> void:
	_msg.text = Texte.t(schluessel)
	UI.hinweis(self, Texte.t("hint.achtung"), Texte.t(schluessel))

func _on_confirm() -> void:
	var burglars := _selected_ids(false)
	var drivers := _selected_ids(true)
	if drivers.is_empty():
		_warnen("org.msg_fahrer")
		return
	if burglars.is_empty():
		_warnen("org.msg_einbrecher")
		return
	if Game.car_id == "":
		_warnen("org.msg_kein_wagen")
		return
	if Game.money < _cost():
		_warnen("org.msg_geld")
		return
	var best: String = drivers[0]
	for id in drivers:
		if int(_crew_by_id(id).skills.get("FAHREN", 0)) > int(_crew_by_id(best).skills.get("FAHREN", 0)):
			best = id
	Game.driver = _crew_by_id(best).duplicate(true)
	Game.driver["gear"] = _gear_pick[best]
	Game.team = []
	for id in burglars:
		var c: Dictionary = _crew_by_id(id).duplicate(true)
		c["gear"] = _gear_pick[id]
		Game.team.append(c)
	main.go("planner")


## Testhilfe: Beispielteam mit einer Fahrerin und Kleidung für Teodor.
func _on_example() -> void:
	for c in GameData.CREW:
		_selected[c.id] = c.id in ["teo", "ilja", "rosa", "greta"]
		_gear_pick[c.id] = ["gloves", "sneakers"] if c.id == "teo" else []
	for t in ["lockpick", "crowbar", "bypass"]:
		Game.tools_owned[t] = true
	for g in ["gloves", "sneakers"]:
		Game.gear_owned[g] = true
	_msg.text = Texte.t("org.msg_beispiel")
	_build_people()
	_build_shop()
	_refresh_summary()


## Spalte, die bei wenig Höhe selbst scrollt. So bleibt die Leiste unten immer sichtbar.
func _scroll_col(content: Control) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 0)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	return sc


## Ist in der Mitte alles zugeklappt, gibt sie auch Breite an die Personen ab.
func _folgt_breite(id: String, bereich: PanelContainer) -> void:
	var kopf: Button = bereich.get_child(0).get_child(0)
	_mitte_bereiche[id] = kopf
	kopf.toggled.connect(func(_an: bool) -> void: _breite_mitte())
	_breite_mitte()


func _breite_mitte() -> void:
	if _mitte == null:
		return
	var offen := _mitte_bereiche.values().any(func(k) -> bool: return is_instance_valid(k) and k.button_pressed)
	_mitte.custom_minimum_size.x = 440 if offen else 300
	_mitte.size_flags_horizontal = Control.SIZE_EXPAND_FILL if offen else Control.SIZE_FILL


## Ein Block der Mittelspalte: füllt die Höhe, alle Blöcke bekommen gleich viel davon
func _block(content: Control) -> Control:
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_stretch_ratio = 1.0
	return content


func _card(content: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.card_style())
	p.add_child(content)
	return p


func _l(t: String, size := 14, col := Color(0.92, 0.9, 0.85)) -> Label:
	var lbl := UI.label(t, size, col)
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	return lbl


func _w(t: String, size := 14, col := Color(0.92, 0.9, 0.85)) -> Label:
	return UI.label(t, size, col, true)


func _fmt(n: int) -> String:
	return GameData.geld(n)
