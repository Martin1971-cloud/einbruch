class_name PlannerAktion
extends PlannerDaten
## Planer, Ablauf: Aktionen bearbeiten, Speichern, Vorschau und Wiedergabe, Klicks auf den Grundriss.

func _on_floor(fl: Dictionary) -> void:
	var rows: Array = fl.rows
	_grid.alle_etagen = false
	_grid.view_floor = _floor_list().find(fl)
	_grid.queue_redraw()
	_grid.focus_on(Vector2(10, (float(rows[0]) + float(rows[1])) * 0.5), 1.0, true)  # ganze Etage sichtbar, dann selbst vergrößern
	_preview.text = Texte.t("plan.etage_angezeigt") % Texte.t(str(fl.name))

## Alle Etagen übereinander zeigen (ohne Verdeckung), Ansicht auf das ganze Gebäude.
func _on_alle_etagen() -> void:
	_grid.alle_etagen = true
	_grid.view_floor = -1
	_grid.queue_redraw()
	_grid.focus_on(Vector2(10, float(target.map.size()) * 0.5), 1.0, true)

## Schriftgröße für Ablaufplan und Vorschau, zwischen TEXT_MIN und TEXT_MAX.
## Schrift für Fehlermeldungen (Vorschau und Ablaufplan): so klein, dass jede Meldung in eine Zeile passt.
const FEHLER_GROESSE := 11

func _set_text_size(v: int) -> void:
	_text_size = clampi(v, TEXT_MIN, TEXT_MAX)
	if _text_lbl != null:
		_text_lbl.text = str(_text_size)
	for rt in [_steps_rt, _preview]:
		if rt != null:
			rt.add_theme_font_size_override("normal_font_size", _text_size)
	if _gantt != null:
		_gantt.text_size = _text_size - 2  # Zeitleiste etwas kleiner als die Textfelder
		_gantt.queue_redraw()
	# Team und Knöpfe der Zeitleiste folgen dem Regler
	if _timeline_col != null:
		_shrink_text(_timeline_col, _text_size)
	if _team_box != null:
		_refresh_team()

## Pulldown zum Bearbeiten einer Aktion (öffnet sich beim Klick auf den Balken).
## Eine Zeile im Ablaufplan: Zeitraum, Person (nur in der zeitlichen Ansicht), Aktion und Ergebnis.
func _schritt_zeile(s: Dictionary, mit_name: bool) -> String:
	var span := "[color=#f0c060]%s–%s[/color]" % [Sim.clock(s.start), Sim.clock(s.end)]
	var wer := "  %s:" % s.who if mit_name else ""
	if s.fehler != "":
		return "[font_size=%d]%s%s [color=salmon]✗ %s[/color][/font_size]" % [FEHLER_GROESSE, span, wer, s.text]
	var res_txt := "  [color=lightgreen]→ %s[/color]" % s.ergebnis if s.ergebnis != "" else ""
	return "%s%s %s%s" % [span, wer, s.text, res_txt]

## Kopf eines Personenblocks: Name und Ergebnis (im Auto ab wann, oder steigt nicht ein).
func _person_kopf(c: Dictionary, schritte: Array) -> String:
	if not _endet_am_wagen(plans[c.id]):
		return "[b]%s[/b]  [color=orange]%s[/color]" % [c.name, Texte.t("plan.person_offen")]
	var ende := 0.0
	for s in schritte:
		if s.id == c.id:
			ende = maxf(ende, float(s.end))
	return "[b]%s[/b]  [color=lightgreen]%s[/color]" % [c.name, Texte.t("plan.person_im_auto") % Sim.clock(ende)]

## Meilensteine aus der Simulation: Haupttür offen, Alarm aus, alle im Auto. Nur erreichte Ereignisse, ohne Fehler.
## Wartezeit bis zu einem Meilenstein: Abstand zwischen dem Ende des Plans der Person und dem Eintreffen in der Vorschau.
## Ist der Meilenstein in der Vorschau nicht erreicht, bleibt die Dauer offen.
func _warte_text(ms: String) -> String:
	var zeit := -1.0
	for m in _meilensteine(_res):
		if str(m.get("ms", "")) == ms:
			zeit = float(m.t)
	if zeit < 0.0:
		return Texte.t("plan.dauer_offen")
	var segs: Array = _res.get("segments", {}).get(_active, []) if _res != null else []
	var stand := 0.0
	if not segs.is_empty():
		stand = float(segs[-1].end)
	return _dauer_text(maxf(0.0, zeit - stand))

func _meilensteine(res: Dictionary) -> Array:
	var out: Array = []
	var tuer: float = -1.0
	var alarm: float = -1.0
	var im_auto: Dictionary = {}
	for c in Game.team:
		var plan: Array = plans[c.id]
		for seg in res.get("segments", {}).get(c.id, []):
			var idx := int(seg.i)
			if idx >= plan.size() or str(seg.get("fail", "")) != "":
				continue
			var act: Dictionary = plan[idx]
			var ende := float(seg.end)
			if act.t == "OPEN" and act.get("on", "") == "eingangstuer" and (tuer < 0.0 or ende < tuer):
				tuer = ende
			if act.t == "TOOL" and target.has("panel") and act.get("on", "") == target.panel.id and (alarm < 0.0 or ende < alarm):
				alarm = ende
			if act.t == "MOVE" and act.get("board", false):
				im_auto[c.id] = maxf(float(im_auto.get(c.id, 0.0)), ende)
	if tuer >= 0.0:
		out.append({"t": tuer, "ms": "tuer_offen", "text": Texte.t("ms.tuer_offen"), "color": Color(0.55, 0.8, 1.0)})
	# Probleme: Alarm und fehlgeschlagene Schritte, rot markiert
	var ausgefallen := 0
	for c in Game.team:
		for seg in res.get("segments", {}).get(c.id, []):
			if str(seg.get("fail", "")) != "" and ausgefallen < 3:
				ausgefallen += 1
				out.append({"t": float(seg.start), "text": Texte.t("ms.fehler"), "color": Color(1.0, 0.45, 0.45)})
	if float(res.get("alarm_time", -1.0)) >= 0.0:
		out.append({"t": float(res.alarm_time), "text": Texte.t("ms.alarm"), "color": Color(1.0, 0.35, 0.35)})
	if alarm >= 0.0:
		out.append({"t": alarm, "ms": "alarm_aus", "text": Texte.t("ms.alarm_aus"), "color": Color(1.0, 0.75, 0.4)})
	if float(res.get("einstieg_time", -1.0)) >= 0.0:
		out.append({"t": float(res.einstieg_time), "ms": "einstieg", "text": Texte.t("ms.einstieg"), "color": Color(0.75, 0.9, 0.6)})
	if im_auto.size() == Game.team.size() and not Game.team.is_empty():
		var letzter := 0.0
		for t in im_auto.values():
			letzter = maxf(letzter, float(t))
		out.append({"t": letzter, "text": Texte.t("ms.alle_im_auto"), "color": Color(0.55, 0.9, 0.55)})
	return out

## Umschalter Zeitleiste/Phasen: genau eine Ansicht ist sichtbar. Die Zeitleiste bleibt die Hauptansicht.
func _zeige_phasen(an: bool) -> void:
	_gantt.visible = not an
	_kanban.visible = an

## Kanban: je Phase eine Spalte, je Schritt eine Karte in Personenfarbe. Klick wählt den Schritt aus.
func _baue_kanban(schritte: Array) -> void:
	for ch in _kanban.get_children():
		_kanban.remove_child(ch)
		ch.queue_free()
	for phase in PHASEN:
		var spalte := VBoxContainer.new()
		spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spalte.add_theme_constant_override("separation", 4)
		spalte.add_child(_l(Texte.t("kanban." + phase), 14, Color(0.97, 0.82, 0.42)))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 110)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var karten := VBoxContainer.new()
		karten.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		karten.add_theme_constant_override("separation", 4)
		scroll.add_child(karten)
		spalte.add_child(scroll)
		for s in schritte:
			if s.phase != phase:
				continue
			var karte := Button.new()
			karte.alignment = HORIZONTAL_ALIGNMENT_LEFT
			karte.text = "%s  %s  %s" % [Sim.clock(s.start), s.who, s.text]
			if s.fehler != "":
				karte.text += "  ✗"
			karte.add_theme_color_override("font_color", CREW_COL.get(s.id, Color.WHITE))
			karte.pressed.connect(_select_step.bind(s.id, int(s.i)))
			karten.add_child(karte)
		_kanban.add_child(spalte)

## Umschalter der Liste: nach Person oder zeitlich.
func _toggle_liste() -> void:
	_liste_nach_person = not _liste_nach_person
	_liste_btn.text = Texte.t("plan.ansicht_zeit" if _liste_nach_person else "plan.ansicht_person")
	if _res != null:
		_refresh_timeline(_res)

## Klick auf einen Balken: den Schritt auswählen und seine Details zeigen (Bearbeiten über die Detailzeile).
func _select_step(crew_id: String, idx: int) -> void:
	_sel = {"id": crew_id, "i": idx}
	_grid.marked_step = {"id": crew_id, "i": idx}
	_grid.zeige_schritt(crew_id, idx)
	_grid.queue_redraw()
	_detail_btn.visible = true

## Hover über einer Marke im Grundriss: der Balken in der Zeitleiste wird größer. Leer = zurücknehmen.
func _hervorheben(crew_id: String, idx: int) -> void:
	_gantt.hervor = {"id": crew_id, "i": idx}
	_gantt.queue_redraw()

func _open_editor(crew_id: String, idx: int) -> void:
	var plan: Array = plans.get(crew_id, [])
	if idx < 0 or idx >= plan.size():
		return
	var pop := PopupPanel.new()
	pop.add_theme_stylebox_override("panel", UI.card_style())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(440, 0)
	pop.add_child(v)
	v.add_child(_l(Texte.t("plan.aktion_bearbeiten"), 11, Color(0.89, 0.71, 0.35)))
	var ed := Lane.new(crew_id)
	ed.setup(plan, _options)
	ed.changed.connect(_on_changed)
	ed.changed.connect(func(): pop.queue_free())
	v.add_child(ed._row(idx))
	v.add_child(UI.button(Texte.t("plan.schliessen"), func(): pop.queue_free(), 120))
	add_child(pop)
	pop.popup_centered(Vector2i(460, 150))

func _refresh_all() -> void:
	_refresh_grid()
	_refresh_team()
	_refresh_checklist()

func _refresh_grid() -> void:
	var lvl: int = int(Game.intel.get(target.id, 0))
	_grid.alles_bekannt = Game.ermittlung_key(target.id) == "stadt.erm_beide"
	_grid.set_state(target, lvl, plans, Game.team)
	# Ist alles bekannt (Umsehen und Informant), steht hier nichts mehr: die Hinweise braucht man dann nicht
	var schluessel := Game.ermittlung_key(target.id)
	_intel_label.text = "" if schluessel == "stadt.erm_beide" else Texte.t("stadt.ermittlung") % Texte.t(schluessel)

func _refresh_team() -> void:
	for c in _team_box.get_children():
		c.queue_free()
	_team_btns = {}
	_team_box.add_child(_l(Texte.t("plan.person_waehlen"), 12, Color(0.89, 0.71, 0.35)))
	for i in range(Game.team.size()):
		_fuege_team_zeile(i, Game.team[i])
	if not Game.driver.is_empty():
		_team_box.add_child(_l(Texte.t("plan.fahrer_zeile") % [Game.driver.name, int(Game.driver.skills.get("FAHREN", 0))], 12, Color(0.85, 0.85, 0.9)))
	_zeige_teamabwaegung()
	_shrink_text(_team_box, _text_size)
	_update_team_floors()

# Eine Person in der Teamliste: Auswahlknopf mit Fähigkeiten, Haken und Farbpunkt, darunter ggf. ihr Warten.
func _fuege_team_zeile(i: int, c: Dictionary) -> void:
	var role: String = Texte.t(str(c.get("role", "")))
	var b := UI.button("%d   %s%s" % [i + 1, c.name, "  ·  " + role if role != "" else ""], _on_pick.bind(c.id), 0)
	b.set_meta("base", b.text)
	b.add_theme_font_size_override("font_size", _text_size)
	b.custom_minimum_size = Vector2(0, 24)
	b.toggle_mode = true
	b.button_pressed = _active == c.id
	b.custom_minimum_size = Vector2(0, 36)
	var sk: Dictionary = c.skills
	var parts: Array = []
	for k in sk:
		parts.append("%s %d %%" % [{"TECH": Texte.t("skill.technik"), "FORCE": Texte.t("skill.kampf"), "ELECTRONICS": Texte.t("skill.elektronik"), "FAHREN": Texte.t("skill.fahren")}.get(k, k), int(sk[k])])
	b.tooltip_text = Texte.t("plan.faehig_tip") % ", ".join(parts)
	var col: Color = CREW_COL.get(c.id, Color.WHITE)
	b.add_theme_color_override("font_color", col)
	# Gewählte Person: farbiger Rahmen und Hintergrund in der Personenfarbe
	if _active == c.id:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col, 0.22)
		sb.set_border_width_all(2)
		sb.border_color = col
		sb.set_corner_radius_all(4)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
	# Tickbox: angehakt = diese Person ist ausgewählt (auch über die Zahlentasten)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var cb := CheckBox.new()
	cb.button_pressed = _active == c.id
	cb.toggled.connect(_on_check.bind(c.id))
	row.add_child(cb)
	# Farbpunkt: dieselbe Farbe wie die Aktionsmarken im Grundriss
	var dot := ColorRect.new()
	dot.color = col
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	_team_box.add_child(row)
	_team_btns[c.id] = b
	# Wartet die Person auf einen Zustand, steht das in der Teamkarte (sonst übersieht man es leicht)
	for act in plans.get(c.id, []):
		if str(act.get("t", "")) == "WARTE_AUF":
			_team_box.add_child(_l("    " + Texte.t("plan.wartet_auf") % Texte.t("ms." + str(act.get("ms", ""))), 12, Color(0.92, 0.85, 0.55)))

# Teamgröße mit Kosten (sofort) und voraussichtlicher Zeit (nach der ersten Vorschau): die Abwägung bewusst treffen
func _zeige_teamabwaegung() -> void:
	var kosten_team: int = Game.team_fee_total() + (0 if Game.driver.is_empty() or Game.team.any(func(c): return c.id == Game.driver.get("id", "")) else int(Game.driver.get("fee", 0))) + int(GameData.car_now(Game.car_id, 85.0).get("rent", 0))
	var zeit_txt: String = Sim.clock(float(_res.get("time", 0.0))) if _res.has("time") else Texte.t("plan.zeit_offen")
	_team_box.add_child(_l(Texte.t("plan.team_abwaegung") % [Game.team.size(), _fmt(kosten_team), zeit_txt], 12, Color(0.92, 0.85, 0.55)))
	var geld := Game.geldhinweis(kosten_team)
	if geld != "":
		_team_box.add_child(_l(geld, 12, Color(0.92, 0.55, 0.45)))
	_team_box.add_child(_l(Texte.t("plan.aktion_anklicken"), 12, Color(0.89, 0.71, 0.35)))

## Person auswählen (Team-Schaltfläche, Klick auf die Figur im Grundriss oder Zahlentaste 1 bis 9).
## Eine Handlung der Einführung ist erledigt: der Schritt verschwindet aus der Leiste.
func _einf_ereignis(schritt: String) -> void:
	if not Game.hints_enabled:
		return
	Game.hints_seen["einf_" + schritt] = true
	_banner_aktualisieren()

## Person wählen durch den Spieler: zählt als Schritt der Einführung.
func _on_pick(id: String) -> void:
	_einf_ereignis("person")
	_setze_person(id)

## Person wählen ohne Zutun des Spielers (Startauswahl): zählt nicht als Schritt.
func _setze_person(id: String) -> void:
	_active = id
	_grid.selected_id = id
	_grid.follow = true  # Auswahl stellt das Folgen beim Abspielen wieder her
	# Ansicht gleitet auf die gewählte Person (Startposition), damit man sie sofort findet
	for c in Game.team:
		if c.id == id and c.has("start"):
			_grid.focus_on(Vector2(Sim._v2i(c.start)), GridView.FOCUS_ZOOM, true)
	_refresh_team()
	_preview.text = Texte.t("plan.ausgewaehlt_hinweis") % _crew_name(_active)

## Tickbox neben einer Person: an = auswählen, aus = Auswahl aufheben.
func _on_check(on: bool, id: String) -> void:
	if on:
		_on_pick(id)
	elif _active == id:
		_active = ""
		_grid.selected_id = ""
		_refresh_team()
		_preview.text = Texte.t("plan.keine_person")

func _add(id: String, action: Dictionary) -> void:
	plans[id].append(action)
	_history.append(id)

## Tab: nächste (Shift+Tab: vorige) Person im Team wählen.
func _cycle_pick(d: int) -> void:
	var n := Game.team.size()
	var idx := 0
	for i in range(n):
		if Game.team[i].id == _active:
			idx = i
	_on_pick(Game.team[posmod(idx + d, n)].id)

func _refresh_saved_list() -> void:
	if _saved_opt == null:
		return
	_saved_opt.clear()
	for e in _saved_for_target():
		_saved_opt.add_item(str(e.name))

## Fluchtwagen im Planer: kein Wagen, die gekauften Wagen und der Leihwagen, solange er gemietet ist.
## Die Wahl ist dieselbe wie im Autohaus (Game.car_id).
func _refresh_car_list() -> void:
	if _car_opt == null:
		return
	_car_opt.clear()
	_car_ids = [""]
	_car_opt.add_item(Texte.t("plan.kein_wagen"))
	for cid in GameData.CARS:
		if Game.cars_owned.has(cid) or (cid == "limo" and Game.car_id == "limo"):
			_car_ids.append(cid)
			_car_opt.add_item(Texte.t(GameData.CARS[cid].name))
	_car_opt.select(maxi(0, _car_ids.find(Game.car_id)))

func _on_car_selected(idx: int) -> void:
	Game.car_id = str(_car_ids[idx])
	_on_preview()

## Planung speichern: Name aus dem Feld (sonst „Planung N“). Gleicher Name überschreibt.
func _save_plan() -> void:
	var nm := _plan_name.text.strip_edges()
	var list: Array = _saved_for_target().duplicate(true)
	if nm == "":
		nm = Texte.t("plan.planung_nr") % (list.size() + 1)
	var ids: Array = []
	for c in Game.team:
		ids.append(c.id)
	var entry := {"name": nm, "team": ids, "plans": plans.duplicate(true)}
	var replaced := false
	for i in range(list.size()):
		if str(list[i].name) == nm:
			list[i] = entry
			replaced = true
	if not replaced:
		list.append(entry)
	Game.saved_plans[target.id] = list
	Game.save_game()
	_refresh_saved_list()
	_on_preview()
	_preview.text = Texte.t("plan.gespeichert") % nm
	var warnung := _speicher_warnung()
	if warnung != "":
		UI.hinweis(self, Texte.t("hint.achtung"), warnung)

## Hinweis beim Speichern: kein Wagen, zu wenig Sitze oder sicher zu geringe Zuladung. Speichern bleibt in jedem Fall erlaubt.
func _speicher_warnung() -> String:
	if Game.car_id == "":
		return Texte.t("plan.speichern_kein_wagen")
	var zeilen: Array = []
	if _sitze_zu_klein():
		zeilen.append(Texte.t("plan.sitze_zu_klein") % [Game.team.size(), _sitze()])
	if _zuladung_luecke() > 0.0:
		zeilen.append(Texte.t("plan.zuladung_passt_nicht") % [_beute_gewicht(), _zuladung()])
	elif _koennte_zuladung():
		zeilen.append(Texte.t("plan.zuladung_vielleicht") % _zuladung())
	return "\n\n".join(zeilen)

## Gespeicherte Planung laden. Nur Personen, die im Team sind, bekommen ihren Plan.
func _load_plan() -> void:
	var idx := _saved_opt.selected
	var list := _saved_for_target()
	if idx < 0 or idx >= list.size():
		return
	var entry: Dictionary = list[idx]
	for c in Game.team:
		plans[c.id] = entry.plans.get(c.id, []).duplicate(true) if entry.plans.has(c.id) else []
	_on_changed()
	_preview.text = Texte.t("plan.geladen") % entry.name

func _undo() -> void:
	if _history.is_empty():
		_preview.text = Texte.t("plan.nichts_zurueck")
		return
	var id: String = _history.pop_back()
	if plans[id].is_empty():
		_undo()
		return
	var segs: Array = _res.get("segments", {}).get(id, []) if _res != null else []
	var last_idx: int = plans[id].size() - 1
	plans[id].pop_back()
	_on_changed()
	for s in segs:
		if int(s.get("i", -1)) == last_idx:
			_playhead = float(s.start)
	_preview.text = Texte.t("plan.zurueckgenommen") % _crew_name(id)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or (event.keycode == KEY_Z and event.ctrl_pressed)):
		_undo()
		return
	# Tastenkürzel: Leertaste spielt ab, Tab wechselt die Person, Entf nimmt die letzte Aktion zurück
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_on_play()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_TAB and not Game.team.is_empty():
			_cycle_pick(-1 if event.shift_pressed else 1)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_DELETE:
			_undo()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.keycode - KEY_0
		if n >= 1 and n <= Game.team.size():
			_on_pick(Game.team[n - 1].id)

func _on_palette(kind: String) -> void:
	if _active == "":
		_preview.text = Texte.t("plan.zuerst_person")
		return
	_on_dropped(_active, kind)

func _refresh_checklist() -> void:
	for c in _checklist.get_children():
		c.queue_free()
	var quelle: Dictionary = Game.quelle_of(target.id)
	var hat_umsehen := int(quelle.get("look", 0)) >= 1
	var hat_informant := bool(quelle.get("inf", false))
	var has_door := false
	var has_car_call := false
	var has_car_move := false
	for c in Game.team:
		for a in plans[c.id]:
			if a.t == "TOOL":
				has_door = true
			if a.t == "CALL_CAR":
				has_car_call = true
			if a.t == "MOVE" and a.get("to", "") == "fluchtwagen":
				has_car_move = true
	var items := [
		[Texte.t("plan.chk_info"), hat_umsehen or hat_informant],
		[Texte.t("plan.chk_grundriss"), true],
		[Texte.t("plan.chk_sicherheit"), hat_informant],
		[Texte.t("plan.chk_zugang"), has_door],
		[Texte.t("plan.chk_flucht"), all_at_car()],
	]
	for it in items:
		var h := HBoxContainer.new()
		var lbl := _l(it[0], 13, Color(0.9, 0.9, 0.92))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(lbl)
		h.add_child(_l("✓" if it[1] else "○", 15, Color(0.4, 0.9, 0.5) if it[1] else Color(0.5, 0.55, 0.62)))
		_checklist.add_child(h)

func _on_dropped(crew_id: String, kind: String) -> void:
	var action := _default_action(kind)
	if action.t == "TOOL" and not Game.tools_owned.has(action.tool):
		_preview.text = Texte.t("plan.kein_werkzeug")
		return
	_add(crew_id, action)
	_on_changed()

func _on_changed() -> void:
	_refresh_grid()
	_refresh_checklist()
	_on_preview()
	_zeige_etage_der_planung()

## Planung: Die Ansicht geht mit der gewählten Person in deren Etage, nachdem sie die Treppe genommen hat.
## Die Etage ergibt sich aus Startfeld und den Treppenschritten des Plans (nicht aus dem Endstand am Wagen).
func _zeige_etage_der_planung() -> void:
	if _floor_list().is_empty() or _active == "":
		return
	var i := _etage_nach_plan(_active)
	if i >= 0 and i != _grid.view_floor:
		var rows: Array = _floor_list()[i].rows
		_grid.view_floor = i
		_grid.queue_redraw()
		_grid.focus_on(Vector2(10, (float(rows[0]) + float(rows[1])) * 0.5), 1.0, true)

## Etage einer Person nach ihrem Plan: Start auf der Etage ihres Startfeldes, jeder Treppenschritt wechselt sie.
func _etage_nach_plan(id: String) -> int:
	var start := -1
	for c in Game.team:
		if c.id == id and c.has("start"):
			start = _etage_von_zeile(int(Sim._v2i(c.start).y))
	if start < 0:
		return -1
	var etage := start
	for a in plans.get(id, []):
		if a.t == "TREPPE":
			etage = 1 - etage if _floor_list().size() == 2 else etage
	return etage

## Index der Etage zu einer Kartenzeile (-1 ohne Etagen).
func _etage_von_zeile(y: int) -> int:
	for i in range(_floor_list().size()):
		var rows: Array = _floor_list()[i].rows
		if y >= int(rows[0]) and y < int(rows[1]):
			return i
	return -1

## Zuletzt angezeigte Fehler: der Hinweis erscheint nur, wenn sich etwas geändert hat.
var _gezeigt := ""

## Wird vom Planer überschrieben: baut die Navigationsleiste neu auf, damit „Ausführung“ den aktuellen Stand zeigt.
func _aktualisiere_nav() -> void:
	pass

func _on_preview() -> void:
	var cfg := _config()
	var res := Sim.preview(cfg.target, cfg.team, cfg.plans, cfg.car, cfg.karte)
	_refresh_timeline(res)
	var fracht := _zuladung_luecke()
	var koennte := _koennte_zuladung()
	var luecke := _traglast_luecke()
	# Ausführung ist nur bereit, wenn die Planung ohne Fehler ist und Team und Fahrzeug stimmen
	# Die Kopfzeile wird bereit, sobald eine gespeicherte Planung alle im Auto zeigt (die Auswahl fragt dann nach)
	Game.ausfuehrung_cfg = cfg if _gespeichert_bereit() and not Game.team.is_empty() and Game.car_id != "" and not _sitze_zu_klein() else {}
	_aktualisiere_nav()
	_zeige_fahrzeug_hinweis(fracht, koennte, luecke)
	var msgs := _vorschau_zeilen(res, fracht, koennte, luecke)
	_fuege_laerm_zeile(msgs, res)
	msgs.append(Texte.t("plan.auszahlung_zeile") % [_fmt(int(res.schaetzung)), int(res.heat)])
	if Game.car_id != "":
		msgs.append(Game.auffaelligkeit_anzeige(Game.car_id))
	var kosten := _kosten_aufteilung()
	msgs.insert(0, _team_kosten_zeile(res, kosten))
	# Warnung nur, wenn der Spieler die Beute kennt: sonst verriete sie den Wert
	if GameData.verlustgefahr(int(res.schaetzung), kosten.cost) and _beute_bekannt():
		msgs.insert(1, Texte.t("plan.honorar_warnung"))
	_preview.text = "\n".join(msgs)

## Zuladung des gewählten Fluchtwagens in kg, ganzzahlig für die Anzeige
func _zuladung() -> int:
	return int(GameData.CARS[Game.car_id].zuladung)

## Sitzzahl des gewählten Fluchtwagens
func _sitze() -> int:
	return int(GameData.CARS[Game.car_id].sitze)

# Auffällige Fehler und Fahrzeugprobleme im Planungsfenster: ein Hinweis, den man wegklicken muss (nur bei Änderung)
func _zeige_fahrzeug_hinweis(fracht: float, koennte: bool, luecke: float) -> void:
	var sitze := _sitze_zu_klein()
	var sig := "%s||%s||%s||%s||%s" % [str(fracht), str(koennte), str(luecke), str(sitze), "|".join(_problems)]
	if sig != _gezeigt and (fracht > 0.0 or koennte or luecke > 0.0 or sitze or not _problems.is_empty()):
		_zeige_popup(fracht, koennte, luecke, sitze)
	_gezeigt = sig

func _zeige_popup(fracht: float, koennte: bool, luecke: float, sitze: bool) -> void:
	var text := ""
	if sitze:
		text += Texte.t("plan.sitze_zu_klein") % [Game.team.size(), _sitze()] + "\n\n"
	if fracht > 0.0:
		text += Texte.t("plan.zuladung_passt_nicht") % [_beute_gewicht(), _zuladung()] + "\n\n"
	elif koennte:
		text += Texte.t("plan.zuladung_vielleicht") % _zuladung() + "\n\n"
	if luecke > 0.0:
		text += Texte.t("plan.traglast_passt_nicht") % [_traglast_team(), _beute_gewicht(), luecke] + "\n\n"
		if _zweite_person_reicht():
			text += Texte.t("plan.traglast_zweite_person") + "\n\n"
	if not _problems.is_empty():
		text += Texte.t("plan.n_aktionen_kaputt_plain") % _problems.size() + "\n" + "\n".join(_problems)
	UI.hinweis(self, Texte.t("hint.achtung"), text)

# Die Zeilen der Vorschau: Fahrzeug, Traglast, Hindernisse, Alarm, Überschneidungen, Ergebnis und Dauer.
func _vorschau_zeilen(res: Dictionary, fracht: float, koennte: bool, luecke: float) -> Array:
	var msgs: Array = []
	if koennte and fracht <= 0.0:
		msgs.append("[color=orange]%s[/color]" % (Texte.t("plan.zuladung_vielleicht") % _zuladung()))
	if fracht > 0.0:
		msgs.append("[color=salmon]%s[/color]" % (Texte.t("plan.zuladung_passt_nicht") % [_beute_gewicht(), _zuladung()]))
	if luecke > 0.0:
		msgs.append("[color=salmon]%s[/color]" % (Texte.t("plan.traglast_passt_nicht") % [_traglast_team(), _beute_gewicht(), luecke]))
		if _zweite_person_reicht():
			msgs.append("[color=orange]%s[/color]" % Texte.t("plan.traglast_zweite_person"))
	# Unfertige Planung: nur ein Hinweis in der Vorschau, kein Popup (der Plan ist ja noch nicht fertig)
	for hinweis in _nicht_am_wagen():
		msgs.append("[color=orange]%s[/color]" % hinweis)
	# Alarm durch Sensor oder Lärm: der auslösende Melder wird genannt
	if str(res.get("alarm_source", "")) != "":
		msgs.append("[color=salmon]⚠ %s[/color]" % (Texte.t("sim.alarm") % [res.alarm_source, float(res.get("alarm_time", 0.0))]).split(" Police", 1)[0])
	for line in res.get("ueberschneidung_zeilen", []):
		msgs.append("[color=orange]%s[/color]" % (Texte.t("plan.ueberschneidung") % str(line)))
	var color := "salmon"
	match res.status:
		"ENTKOMMEN":
			color = "lightgreen"
		"ENTKOMMEN_HEISS":
			color = "yellow"
	msgs.append("[color=%s][b]%s[/b][/color] – %s" % [color, _status_text(res.status), res.reason])
	msgs.append(Texte.t("plan.wagen_zuladung") % int(res.get("car_zuladung", 0.0)))
	if Game.car_id != "":
		msgs.append(Texte.t("plan.wagen_sitze") % _sitze())
	if _sitze_zu_klein():
		msgs.insert(0, "[color=salmon]%s[/color]" % (Texte.t("plan.sitze_zu_klein") % [Game.team.size(), _sitze()]))
	if not Game.team.is_empty():
		msgs.append(Texte.t("plan.traglast_zeile") % [_traglast_team(), _beute_gewicht()] if _beute_bekannt() else Texte.t("plan.traglast_zeile_ohne_beute") % _traglast_team())
	msgs.append_array(_duration_lines(res))
	return msgs

# Lautstärke: lauteste Aktion gegen die Grenze des Gebäudes (Original: Lärm löst den Alarm aus)
func _fuege_laerm_zeile(msgs: Array, res: Dictionary) -> void:
	var peak: float = float(res.get("peak_loud", 0.0))
	var lim: float = float(res.get("max_volume", 0.0))
	var lcol := "lightgreen" if peak <= lim * 0.7 else ("yellow" if peak <= lim else "salmon")
	if peak > LOUD_HINT_DB:
		_show_hint.call_deferred("laut")
	# Farbe UND Wort: die Bedeutung hängt nicht allein an der Farbe (Barrierefreiheit)
	var lwort := Texte.t("laerm.leise") if peak <= lim * 0.7 else (Texte.t("laerm.hoerbar") if peak <= lim else Texte.t("laerm.alarm"))
	msgs.insert(1, Texte.t("plan.lautstaerke") % [lcol, int(peak), lwort, int(lim)])

# Kosten des Teams: Honorare der Personen (inklusive Fahrer), Miete des Wagens und Gesamtsumme
func _kosten_aufteilung() -> Dictionary:
	var drv_fee := 0
	var drv_in_team := false
	for c in Game.team:
		if not Game.driver.is_empty() and c.id == Game.driver.get("id", ""):
			drv_in_team = true
	if not Game.driver.is_empty() and not drv_in_team:
		drv_fee = int(Game.driver.get("fee", 0))
	var rent: int = int(GameData.car_now(Game.car_id, 85.0).get("rent", 0))
	var personen: int = Game.team_fee_total() + drv_fee
	return {"personen": personen, "rent": rent, "cost": personen + rent}

# Teamgröße mit Kosten und Dauer: der Spieler wägt Gewinn gegen Zeit ab
func _team_kosten_zeile(res: Dictionary, kosten: Dictionary) -> String:
	var team_n: int = Game.team.size()
	var net: int = int(res.schaetzung) - int(kosten.cost)
	return Texte.t("plan.team_zeile") % [team_n, _fmt(kosten.cost), _fmt(kosten.personen), _fmt(kosten.rent), "+" if net >= 0 else "", _fmt(net), Sim.clock(float(res.time))]

func _refresh_timeline(res: Dictionary) -> void:
	var crew_info: Array = []
	for i in range(Game.team.size()):
		var c: Dictionary = Game.team[i]
		crew_info.append({"id": c.id, "name": "%d  %s" % [i + 1, c.name], "color": CREW_COL.get(c.id, Color.WHITE)})
	_res = res
	_labels = {}
	_labels_voll = {}
	for c in Game.team:
		var labs: Array = []
		var voll: Array = []
		for a in plans[c.id]:
			# Abhängigkeit kurz am Balken: wer ins Gebäude geht, braucht die Tür
			var marke := " " + Texte.t("plan.braucht_kurz") if _vorbedingung(a) != "" else ""
			labs.append(_kurz(a) + marke)
			voll.append(_describe(a) + marke)
		_labels[c.id] = labs
		_labels_voll[c.id] = voll
	var mx := float(res.time)   # Zeitleiste endet beim Plan; ohne Schritte steht sie auf 00:00
	_gantt.set_data(res.get("segments", {}), _labels, crew_info, mx, float(res.get("alarm_time", -1.0)), _labels_voll)
	_gantt.set_milestones(_meilensteine(res))
	_slider.max_value = mx
	if not _playing:
		_playhead = mx  # nach jeder Änderung den Stand am Planende zeigen (Position der Personen)
	_slider.set_value_no_signal(clampf(_playhead, 0.0, mx))
	_show_at(_playhead)
	var lines: Array = []
	_problems = []
	_grid.set_planned_obj(res.get("states", {}))
	var schritte: Array = _schritte(res)
	_baue_kanban(schritte)
	for s in schritte:
		# Volumen-Fehler entfallen, wenn alles bekannt ist: dann warnt der Hinweis zum Fluchtwagen vorab
		if s.fehler != "" and not (_zuladung_luecke() > 0.0 and "Fluchtwagen" in s.fehler):
			_problems.append("%s %s: %s" % [Sim.clock(s.start), s.who, s.fehler])
	if _liste_nach_person:
		for c in Game.team:
			lines.append(_person_kopf(c, schritte))
			for s in schritte:
				if s.id == c.id:
					lines.append("   " + _schritt_zeile(s, false))
	else:
		for s in schritte:
			lines.append(_schritt_zeile(s, true))
	if lines.is_empty():
		lines.append("[color=gray]%s[/color]" % Texte.t("plan.keine_aktionen"))
	_steps_rt.text = "\n".join(lines)

func _on_play() -> void:
	_einf_ereignis("zeitleiste")
	_grid.follow = true  # beim Abspielen der gewählten Person folgen
	if _playhead >= float(_slider.max_value):
		_playhead = 0.0
	_playing = not _playing
	_play_until = -1.0
	_play_btn.text = Texte.t("plan.pause") if _playing else Texte.t("plan.abspielen")

func _on_speed_pick(i: int) -> void:
	_speed = [1.0, 2.0, 4.0, 8.0][i]

func _on_speed() -> void:
	_speed = {1.0: 2.0, 2.0: 4.0, 4.0: 8.0, 8.0: 1.0}.get(_speed, 2.0)
	_speed_btn.text = "%dx" % int(_speed)

func _on_slider(v: float) -> void:
	_playhead = v
	_show_at(v)

func _seek(t: float) -> void:
	_slider.set_value_no_signal(t)
	_on_slider(t)

func _process(delta: float) -> void:
	if not _playing:
		return
	_playhead += delta * _speed
	var mx := float(_slider.max_value)
	if _play_until >= 0.0 and _playhead >= _play_until:
		_playhead = _play_until
		_play_until = -1.0
		_playing = false
		_play_btn.text = Texte.t("plan.abspielen")
	if _playhead >= mx:
		_playhead = mx
		_playing = false
		_play_btn.text = Texte.t("plan.abspielen")
	_slider.set_value_no_signal(_playhead)
	_show_at(_playhead)

func _show_at(t: float) -> void:
	var frames: Array = _res.get("frames", [])
	var fr := {} if frames.is_empty() else _interp_frame(frames, t)
	_beute_lbl.text = GameData.beute_text(target, fr.get("traeger", {}), int(Game.intel.get(target.id, 0)), GameData.vornamen(Game.team), float(_res.get("car_zuladung", 0.0)))
	if frames.is_empty():
		return
	_endstand_lbl.text = GameData.endstand_text(frames.back(), GameData.vornamen(Game.team))
	_grid.show_end = not _playing
	_grid.set_frame(fr, _res.get("noise", []))
	_folge_etage(fr)
	_gantt.set_playhead(t)
	_time_lbl.text = Sim.clock(t)   # keine Gesamtzeit: die Dauer richtet sich nach den Personen, nur die Polizei setzt eine Grenze
	_update_team_floors()

## Der Bildausschnitt folgt der gewählten Person: Steigt sie die Treppe, wechselt die Ansicht auf ihre neue Etage.
func _folge_etage(fr: Dictionary) -> void:
	if not fr.get("crew", {}).has(_active):
		return
	var y := roundi(float(fr.crew[_active][1]))
	var fl := _floor_list()
	for i in range(fl.size()):
		var rows: Array = fl[i].rows
		if y >= int(rows[0]) and y < int(rows[1]):
			if _grid.view_floor != i:
				_grid.view_floor = i
				_grid.queue_redraw()
			return

## Ausführung (Leiste): bei mehreren gespeicherten Plänen zuerst fragen, mit welchem Plan der Einbruch laufen soll.
func ausfuehren() -> void:
	if _saved_for_target().is_empty():
		UI.hinweis(self, Texte.t("hint.achtung"), Texte.t("plan.erst_speichern"))
		return
	if _sitze_zu_klein():
		UI.hinweis(self, Texte.t("hint.achtung"), Texte.t("plan.sitze_zu_klein") % [Game.team.size(), _sitze()])
		return
	_ask_plan_for_execution()

## Am Wagen heißt: auf dem Wagenfeld oder daneben. Die Simulation zählt das ebenso als Flucht (Nachbarfeld).
func _am_wagen(cell: Vector2i) -> bool:
	var wagen: Vector2i = Sim._v2i(target.points.fluchtwagen)
	return maxi(absi(cell.x - wagen.x), absi(cell.y - wagen.y)) <= 1

## Ein Weg, der am Wagen endet (Feld oder Name), ohne Einsteigen.
func _ist_wagenweg(a: Dictionary) -> bool:
	if a.get("to", "") == "fluchtwagen":
		return true
	if a.has("cell"):
		return _am_wagen(Vector2i(int(a.cell[0]), int(a.cell[1])))
	if a.has("fine"):
		return _am_wagen(Vector2i(floori(a.fine[0] / float(Sim.SUB)), floori(a.fine[1] / float(Sim.SUB))))
	return false

## Der Plan endet mit „Einsteigen“: nur dann sitzt die Person im Auto und gilt als entkommen.
func _endet_am_wagen(pl: Array) -> bool:
	return not pl.is_empty() and bool(pl[-1].get("board", false))

## Jede Person muss am Ende am Fluchtwagen stehen, sonst kommt das Team nicht vom Gelände.
## Fehler: wer eine Planung begonnen hat, aber nicht einsteigen lässt. Ohne Plan gibt es noch keine Meldung.
func _nicht_am_wagen() -> Array:
	var out: Array = []
	for c in Game.team:
		var pl: Array = plans[c.id]
		if not pl.is_empty() and not _endet_am_wagen(pl):
			out.append(Texte.t("plan.endet_nicht_letzte") % c.name.split(" ")[0])
	return out

## Ausführbar ist eine gespeicherte Planung, in der alle Einbrecher im Auto sitzen.
func _gespeichert_bereit() -> bool:
	for e in _saved_for_target():
		if _alle_im_auto(e.plans):
			return true
	return false

func _ask_plan_for_execution() -> void:
	var pop := PopupPanel.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(340, 0)
	box.add_child(_l(Texte.t("plan.welcher_plan"), 15, Color(0.97, 0.85, 0.55)))
	# Nur gespeicherte Planungen. Eine Planung läuft nur, wenn alle Einbrecher im Auto sitzen.
	for e in _saved_for_target():
		var fertig := _alle_im_auto(e.plans)
		# Probelauf: das Ergebnis dieser Planung steht schon im Auswahlfenster, bevor etwas startet
		var beschriftung := "%s  —  %s" % [e.name, _probelauf(e.plans)] if fertig else "%s  (%s)" % [e.name, Texte.t("plan.nicht_alle_im_auto")]
		var knopf := UI.button(beschriftung, func() -> void:
			pop.hide()
			_apply_saved(e)
			_run_execution(), 0)
		knopf.disabled = not fertig
		box.add_child(knopf)
	box.add_child(UI.button(Texte.t("ui.abbrechen"), func() -> void: pop.hide(), 0))
	pop.add_child(box)
	add_child(pop)
	pop.popup_centered()

## Probelauf einer gespeicherten Planung: die Simulation läuft, ohne dass etwas startet. Ergebnis als Text.
func _probelauf(planung: Dictionary) -> String:
	var cfg := _config()
	var res := Sim.preview(cfg.target, cfg.team, planung, cfg.car, cfg.karte)
	return _status_text(str(res.status))

## Alle Einbrecher sitzen nach dieser Planung im Auto.
func _alle_im_auto(gespeichert: Dictionary) -> bool:
	for c in Game.team:
		if not _endet_am_wagen(gespeichert.get(c.id, [])):
			return false
	return not Game.team.is_empty()

## Gespeicherte Planung in die aktuelle Planung übernehmen (ohne Vorschau-Text).
func _apply_saved(entry: Dictionary) -> void:
	for c in Game.team:
		plans[c.id] = entry.plans.get(c.id, []).duplicate(true) if entry.plans.has(c.id) else []
	_on_changed()

func _run_execution() -> void:
	_on_preview()
	# Nicht startbar: die Vorschau zeigt schon, warum
	if Game.ausfuehrung_cfg.is_empty():
		return
	main.go("execution", {"config": Game.ausfuehrung_cfg})

## Testhilfe: Beispielplan mit Lockpick an der Eingangstür, Gemälde, Fluchtwagen.
func _on_example() -> void:
	if Game.target_id == "kiosk":
		var kex := {
			"teo": [
				{"t": "MOVE", "to": "aussen_eingang"},
				{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
				{"t": "OPEN", "on": "eingangstuer"},
				{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
				{"t": "TOOL", "tool": "lockpick", "on": "kasse"},
				{"t": "OPEN", "on": "kasse"},
				{"t": "TAKE", "loot": "kasse"},
				{"t": "CALL_CAR"},
				{"t": "MOVE", "to": "fluchtwagen", "board": true},
			],
			"ilja": [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "MOVE", "to": "fluchtwagen", "board": true}],
			"rosa": [{"t": "MOVE", "to": "fluchtwagen", "board": true}],
		}
		for id in plans:
			plans[id] = kex[id].duplicate(true) if kex.has(id) else []
		_on_changed()
		return
	var ex := {
		"teo": [
			{"t": "MOVE", "cell": [0, 5]}, {"t": "MOVE", "cell": [1, 5]},
			{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"},
			{"t": "OPEN", "on": "eingangstuer"},
			{"t": "MOVE", "cell": [5, 5]}, {"t": "MOVE", "cell": [5, 4]},
			{"t": "TOOL", "tool": "lockpick", "on": "gemaelde"},
			{"t": "OPEN", "on": "gemaelde"},
			{"t": "TAKE", "loot": "gemaelde"},
			{"t": "CALL_CAR"},
			{"t": "MOVE", "to": "fluchtwagen", "board": true},
		],
		"ilja": [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "MOVE", "to": "fluchtwagen", "board": true}],
		"rosa": [{"t": "MOVE", "to": "fluchtwagen", "board": true}],
	}
	for id in plans:
		plans[id] = ex[id].duplicate(true) if ex.has(id) else []
	_on_changed()

## Einmaliger Hinweis (nach dem Klick, damit er das Menü nicht stört).
func _show_hint(id: String) -> void:
	if not Game.hint_once(id):
		return
	var h: Dictionary = GameData.HINTS[id]
	_banner_hinweis = Texte.t(str(h.title)) + ": " + Texte.t(str(h.text))
	_banner_aktualisieren()

## Aktionen auf einem Feld (Gehen, Einsteigen, Tür, Treppe, Posten, Wachen) für die gewählte Person.
func _feld_eintraege(cell: Vector2i) -> Array:
	var eintraege: Array = []
	# Freier Punkt: genau dorthin gehen, wenn er begehbar ist (Wände, Fenster, Vitrinen und Türen sind nicht erlaubt)
	var f := _click_fine
	if f.x >= 0 and Sim.plan_tile(target, f) in ["o", "."]:
		var tuer_f := _tuer_im_weg(Vector2i(floori(f.x / float(Sim.SUB)), floori(f.y / float(Sim.SUB))))
		eintraege.append(_weg_eintrag(tuer_f, {"t": "MOVE", "fine": [f.x, f.y]}))
	elif _walkable(cell):
		var tuer := _tuer_im_weg(cell)
		eintraege.append(_weg_eintrag(tuer, {"t": "MOVE", "cell": [cell.x, cell.y]}))
	# Am Fluchtwagen: einsteigen = Plan beenden (Original: Rückkehr zum Wagen, plLivingsPosAtCar)
	if _am_wagen(cell):
		eintraege.append([Texte.t("plan.einsteigen"), {"t": "BOARD"}, true])
	# Treppenfeld: die Person steigt auf die andere Etage (8 s)
	for pr in target.get("treppen", []):
		if cell == Vector2i(int(pr[0]), int(pr[1])) or cell == Vector2i(int(pr[2]), int(pr[3])):
			# Vom Treppenende aus starten, das der Person am nächsten liegt (sonst läuft sie zum Ende auf der anderen Etage)
			var stand: Vector2i = _stand_after(_active).cell
			var ende_a := Vector2i(int(pr[0]), int(pr[1]))
			var ende_b := Vector2i(int(pr[2]), int(pr[3]))
			var nahe := ende_a if absi(ende_a.x - stand.x) + absi(ende_a.y - stand.y) <= absi(ende_b.x - stand.x) + absi(ende_b.y - stand.y) else ende_b
			eintraege.append([Texte.t("plan.treppe_steigen"), {"t": "TREPPE", "approach": [nahe.x, nahe.y]}, true])
	eintraege.append_array(_object_entries(cell))
	eintraege.append([Texte.t("plan.posten") + _dauer_text(GameData.POSTEN_DAUER_S), {"t": "POSTEN", "sec": GameData.POSTEN_DAUER_S}, true])
	if target.has("panel") and Sim._v2i(target.panel.pos) == cell:
		eintraege.append([Texte.t("plan.bypass"), {"t": "TOOL", "tool": "bypass", "on": target.panel.id}, Game.tools_owned.has("bypass")])
	for g in target.guards:
		if Sim._v2i(g.start) == cell:
			eintraege.append(_wache_eintrag(g, "knock", Texte.t("plan.wache_niederschlagen")))
			eintraege.append(_wache_eintrag(g, "chloroform", Texte.t("plan.chloroform"), Game.tools_owned.has("chloroform")))
	return eintraege

func _on_map_click(cell: Vector2i) -> void:
	_einf_ereignis("feld")
	if _active == "" and not Game.team.is_empty():
		_setze_person(Game.team[0].id)
	# Hinweise: Schaufenster und Treppe beim ersten Anklicken
	for d in target.get("doors", []):
		if Sim._v2i(d.pos) == cell and str(d.get("kind", "")) == "glas" and not bool(d.get("sicher", false)):
			_show_hint.call_deferred("glas")
	for pr in target.get("treppen", []):
		if cell == Vector2i(int(pr[0]), int(pr[1])) or cell == Vector2i(int(pr[2]), int(pr[3])):
			_show_hint.call_deferred("treppe")
	_menu_entries = _feld_eintraege(cell)
	_zeige_menu()

## Klick auf eine Person im Grundriss: sie wird gewählt. Ihr Menü hat die Feldaktionen und die Wartebefehle.
## Der Weg auf das eigene Feld entfällt, die Person steht schon dort.
func _on_person_click(id: String, cell: Vector2i) -> void:
	_on_pick(id)
	var stand: Vector2i = _stand_after(id).cell
	_menu_entries = []
	for e in _feld_eintraege(cell):
		if str(e[1].get("t", "")) == "MOVE" and _weg_zielfeld(e[1]) == stand:
			continue
		_menu_entries.append(e)
	# Warten ist eine Handlung der Person und steht daher nur im Personenmenü
	if target.points.has("eingangstuer"):
		_menu_entries.append([Texte.t("plan.warte_auf") % Texte.t("ms.tuer_offen") + _warte_text("tuer_offen"), {"t": "WARTE_AUF", "ms": "tuer_offen"}, true])
	if target.has("panel"):
		_menu_entries.append([Texte.t("plan.warte_auf") % Texte.t("ms.alarm_aus") + _warte_text("alarm_aus"), {"t": "WARTE_AUF", "ms": "alarm_aus"}, true])
	_menu_entries.append([Texte.t("plan.warte_auf") % Texte.t("ms.einstieg") + _warte_text("einstieg"), {"t": "WARTE_AUF", "ms": "einstieg"}, true])
	if _menu_entries.is_empty():
		return
	_zeige_menu()

## Zielfeld eines Weges (Feld oder Unterfeld), für den Vergleich mit dem Standort.
func _weg_zielfeld(act: Dictionary) -> Vector2i:
	if act.has("cell"):
		return Vector2i(int(act.cell[0]), int(act.cell[1]))
	if act.has("fine"):
		return Vector2i(floori(float(act.fine[0]) / Sim.SUB), floori(float(act.fine[1]) / Sim.SUB))
	return Vector2i(-1, -1)

## Mehrere Personen auf einem Feld: das Menü fragt, welche gemeint ist. Die Auswahl öffnet dann deren Menü.
var _stapel_cell := Vector2i.ZERO

func _on_stack_click(ids: Array, cell: Vector2i) -> void:
	_stapel_cell = cell
	_menu_entries = []
	for id in ids:
		_menu_entries.append([_crew_name(str(id)), {"t": "PERSON", "id": str(id)}, true])
	_zeige_menu()

## Baut das Aktionsmenü aus _menu_entries auf und öffnet es an der Mausposition.
func _zeige_menu() -> void:
	for e in _menu_entries:
		if str(e[1].get("t", "")) in ["OPEN", "CLOSE", "TOOL", "TAKE"]:
			_einf_ereignis("menue")
	if _menu == null:
		_menu = PopupMenu.new()
		_menu.add_theme_font_size_override("font_size", 13)
		add_child(_menu)
		_menu.id_pressed.connect(_on_menu_pick)
	_menu.clear()
	for i in range(_menu_entries.size()):
		var tex := _menu_icon(_menu_entries[i][1])
		if tex != null:
			_menu.add_icon_item(tex, _menu_entries[i][0], i)
		else:
			_menu.add_item(_menu_entries[i][0], i)
		_menu.set_item_disabled(i, not _menu_entries[i][2])
	_menu.position = Vector2i(get_viewport().get_mouse_position())
	_menu.popup()

## Nach einem neuen Schritt: die Zeitleiste spielt genau diesen Schritt ab (die Person läuft dorthin).
## Spielt die Vorschau ab der ersten neuen Aktion (von) bis zum Ende der letzten, damit auch der Weg davor zu sehen ist.
func _watch_last(crew_id: String, von: int) -> void:
	var segs: Array = _res.get("segments", {}).get(crew_id, [])
	if segs.is_empty():
		return
	var seg: Dictionary = segs[-1]
	if int(seg.get("i", -1)) != plans[crew_id].size() - 1:
		return
	for s in segs:
		if int(s.get("i", -1)) == von:
			seg = s
			break
	_playhead = float(seg.start)
	_play_until = float(segs[-1].end)
	_playing = true
	_play_btn.text = Texte.t("plan.pause")

## Kampfsport der gewählten Person (Fahrer ohne Kampfsport zählt mit 1, wie in der Simulation).
func _kampf_von(id: String) -> float:
	return _skill_von(id, "FORCE")


## Menüeintrag für eine Wache: nicht möglich bei zu geringem Kampfsport, riskant im Grenzbereich.
func _wache_eintrag(g: Dictionary, methode: String, name: String, werkzeug_da: bool = true) -> Array:
	var chance := GameData.wache_chance(methode, _kampf_von(_active), float(g.get("kampf", 0)))
	var label := name + _dauer_text(Sim.wache_secs(methode, _kampf_von(_active), float(g.get("kampf", 0))))
	if not werkzeug_da:
		return [label, {"t": "NEUTRALIZE", "guard": g.id, "method": methode}, false]
	if chance <= 0.0:
		label += Texte.t("plan.wache_zu_schwach")
		return [label, {"t": "NEUTRALIZE", "guard": g.id, "method": methode}, false]
	if chance < 1.0:
		label += Texte.t("plan.wache_riskant")
	return [label, {"t": "NEUTRALIZE", "guard": g.id, "method": methode}, true]


## Walk-Eintrag: ist ein Weg durch eine Tür blockiert, die noch zu ist, bleibt der Eintrag gesperrt und nennt die Tür.
func _weg_eintrag(tuer: String, act: Dictionary) -> Array:
	var weg := _weg_text(act)
	if tuer == "":
		return [Texte.t("plan.hierher_gehen") + weg, act, true]
	return [Texte.t("plan.tuer_zuerst") % Texte.t(GameData.name_von(tuer)) + weg, act, false]

func _on_menu_pick(i: int) -> void:
	var e: Array = _menu_entries[i]
	var act: Dictionary = e[1].duplicate(true)
	if act.t == "PERSON":
		_on_person_click(str(act.id), _stapel_cell)
		return
	if act.t == "BOARD":
		_einf_ereignis("einsteigen")
		# Einsteigen: den Wagen rufen (falls noch nicht geschehen) und zum Wagen gehen.
		# Steht die Person schon am Wagen (letzter Weg dorthin), wird dieser Weg zum Einsteigen, sonst entsteht ein zweiter Weg.
		var pl: Array = plans[_active]
		var letzter_weg: bool = not pl.is_empty() and pl[-1].t == "MOVE" and _ist_wagenweg(pl[-1])
		if letzter_weg:
			pl[-1] = {"t": "MOVE", "to": "fluchtwagen", "board": true}
		else:
			if not _has_call_car(_active):
				_add(_active, {"t": "CALL_CAR"})
			_add(_active, {"t": "MOVE", "to": "fluchtwagen", "board": true})
		_on_changed()
		_watch_last(_active, plans[_active].size() - 1)
		_preview.text = Texte.t("plan.steigt_ein") % _crew_name(_active)
		return
	var erste_neue: int = plans[_active].size()
	if act.has("approach"):
		# Erst von der gegenüberliegenden Seite kommen, dann auf das Ziel zugehen (Blickrichtung)
		_add(_active, {"t": "MOVE", "cell": act.approach})
		act.erase("approach")
	_add(_active, act)
	_on_changed()
	_watch_last(_active, erste_neue)
	_preview.text = "[color=lightgreen]%s: %s[/color]" % [_crew_name(_active), e[0]]
