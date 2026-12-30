class_name PlannerAktion
extends PlannerDaten
## Planer, Ablauf: Aktionen bearbeiten, Speichern, Vorschau und Wiedergabe, Klicks auf den Grundriss.

func _on_floor(fl: Dictionary) -> void:
	var rows: Array = fl.rows
	_grid.alle_etagen = false
	_grid.view_floor = _floor_list().find(fl)
	_grid.queue_redraw()
	_grid.focus_on(Vector2(10, (float(rows[0]) + float(rows[1])) * 0.5), 1.0, true)  # ganze Etage sichtbar, dann selbst vergrößern

## Alle Etagen übereinander zeigen (ohne Verdeckung), Ansicht auf das ganze Gebäude.
func _on_alle_etagen() -> void:
	_grid.alle_etagen = true
	_grid.view_floor = -1
	_grid.queue_redraw()
	_grid.focus_on(Vector2(10, float(target.map.size()) * 0.5), 1.0, true)

## Schriftgröße für Zeitleiste und Vorschau, zwischen TEXT_MIN und TEXT_MAX.

func _set_text_size(v: int) -> void:
	_text_size = clampi(v, TEXT_MIN, TEXT_MAX)
	if _preview != null:
		_preview.add_theme_font_size_override("normal_font_size", _text_size)
	if _gantt != null:
		_gantt.text_size = _text_size - 2  # Zeitleiste etwas kleiner als die Textfelder
		_gantt.queue_redraw()
		_zeige_liste()
	# Knöpfe der Zeitleiste folgen dem Regler
	if _timeline_col != null:
		_shrink_text(_timeline_col, _text_size)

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
	var hoch := an and _zeit_kopf.button_pressed  # zugeklappt braucht auch die Phasenansicht keinen Platz
	_zeit_reihe.size_flags_vertical = Control.SIZE_EXPAND_FILL if hoch else Control.SIZE_FILL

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
			karte.pressed.connect(_klick_schritt.bind(s.id, int(s.i)))
			karten.add_child(karte)
		_kanban.add_child(spalte)

## Klick auf einen Balken: den Schritt auswählen; Löschen und Wartezeit stehen unter der Liste.
## Markiert ist immer der Schritt, an dem die Zeitleiste steht. Klick auf Zeile, Balken, Karte oder Nummer springt an
## seinen Anfang; ein zweiter Klick auf denselben Schritt springt ans Planende, dort ist nichts markiert.
func _klick_schritt(crew_id: String, idx: int) -> void:
	if _playing:
		_on_play()
	var zeilen: Array = _zeilen_je_person.get(crew_id, [])
	var n := _zeile_von(zeilen, idx)
	if _sel.get("id", "") == crew_id and int(_sel.get("i", -1)) == idx and n >= 0 and is_equal_approx(_playhead, float(zeilen[n].von)):
		_waehle_ab()
	else:
		_select_step(crew_id, idx)

func _waehle_ab() -> void:
	_vergiss_marke()
	_seek(float(_slider.max_value))
	_zeige_marke()

func _vergiss_marke() -> void:
	_sel = {}
	_sel_zeile = -1

## Erste Listenzeile zum Schritt idx des Plans, sonst -1.
func _zeile_von(zeilen: Array, idx: int) -> int:
	for n in range(zeilen.size()):
		if int(zeilen[n].i) == idx:
			return n
	return -1

## Die Zeile zur Zeit t: die schon markierte, solange t in ihr liegt, sonst die erste laufende. Ein angeklickter Schritt
## ohne Dauer (Wagen rufen) bleibt markiert, solange die Zeitleiste an seinem Anfang steht.
func _zeile_bei(zeilen: Array, t: float) -> int:
	if _sel.get("id", "") == _active and _sel_zeile >= 0 and _sel_zeile < zeilen.size():
		var z: Dictionary = zeilen[_sel_zeile]
		if int(z.i) == int(_sel.i) and (is_equal_approx(t, float(z.von)) or (t > float(z.von) and t < float(z.bis))):
			return _sel_zeile
	for n in range(zeilen.size()):
		if t >= float(zeilen[n].von) and t < float(zeilen[n].bis):
			return n
	return -1

func _folge_zeit(t: float) -> void:
	var zeilen: Array = _zeilen_je_person.get(_active, [])
	var n := _zeile_bei(zeilen, t)
	_sel_zeile = n
	_sel = {} if n < 0 else {"id": _active, "i": int(zeilen[n].i)}
	_zeige_marke()

## Pfeil in der Liste, Marke im Grundriss, Balken in der Zeitleiste und die Fußzeile (nur wenn nichts abläuft).
func _zeige_marke() -> void:
	if _grid.marked_step != _sel:
		_grid.marked_step = _sel.duplicate()
		_grid.queue_redraw()
		_gantt.hervor = _sel.duplicate()
		_gantt.queue_redraw()
	_liste.markiere(_sel_zeile if _sel.get("id", "") == _active else -1)
	var aktion := {} if _playing else _gewaehlte_aktion()
	var anzahl: int = 0 if aktion.is_empty() else plans[_active].size() - int(_sel.i)
	_liste.zeige_fuss(anzahl, float(aktion.sec) if aktion.get("t", "") == "WAIT" else -1.0)

## Der gewählte Schritt und alle danach fallen weg; mitten im Plan wird nichts herausgenommen.
func _loesche_ab_hier() -> void:
	var id := str(_sel.get("id", ""))
	var idx := int(_sel.get("i", -1))
	if idx < 0 or idx >= plans.get(id, []).size():
		return
	var anzahl: int = plans[id].size() - idx
	plans[id].resize(idx)
	for n in range(anzahl):
		var stelle := _history.rfind(id)
		if stelle >= 0:
			_history.remove_at(stelle)
	_vergiss_marke()
	_on_changed()
	_melde(Texte.t("plan.ab_hier_geloescht") % anzahl)

func _setze_wartezeit(sekunden: float) -> void:
	var aktion := _gewaehlte_aktion()
	if aktion.get("t", "") == "WAIT":
		var idx := int(_sel.i)
		aktion.sec = sekunden
		_on_changed()
		_select_step(_active, idx)  # die Vorschau steht nach der Änderung am Ende: zurück zum Schritt

## Die Aktion des gewählten Schritts der aktiven Person, sonst leer.
func _gewaehlte_aktion() -> Dictionary:
	var plan: Array = plans.get(_active, [])
	var idx := int(_sel.get("i", -1)) if _sel.get("id", "") == _active else -1
	return plan[idx] if idx >= 0 and idx < plan.size() else {}

func _select_step(crew_id: String, idx: int) -> void:
	if _active != crew_id:  # die Liste daneben zeigt die Person des Schritts
		_active = crew_id
		_grid.selected_id = crew_id
	var zeilen: Array = _zeilen_je_person.get(crew_id, [])
	_sel = {"id": crew_id, "i": idx}
	_sel_zeile = _zeile_von(zeilen, idx)
	if _sel_zeile >= 0:
		_seek(float(zeilen[_sel_zeile].von))
	_grid.zeige_schritt(crew_id, idx)
	_markiere_person()
	_einschub.zeige("schritte")  # dort stehen Löschen und Wartezeit

## Hover über einer Marke im Grundriss: der Balken in der Zeitleiste wird größer. Leer = zurücknehmen.
func _hervorheben(crew_id: String, idx: int) -> void:
	_gantt.hervor = {"id": crew_id, "i": idx}
	_gantt.queue_redraw()

## Die Nummern der Notizzettel stehen im Grundriss, solange die Notizwand vorn liegt.
func _zeige_notiz(id: String) -> void:
	_notizwand.zeige(id)
	var alle := GameData.ERKENNTNISSE.size()
	_links.setze_titel("notiz", Texte.t("plan.notizwand") % [alle - Game.offen(target.id).size(), alle])
	var vorn := _links.ist_offen() and _links.register.aktiv == "notiz"
	_grid.notizen = Notizwand.marken(target, id) if vorn else []
	_grid.queue_redraw()


## Ein offener Zettel wurde angeklickt: beobachten oder den Informanten bezahlen, ohne die Planung zu verlassen.
func _ermittle(erkenntnis: String) -> void:
	var informant := erkenntnis == "informant"
	if informant and Game.money < int(target.price_intel):
		_notizwand.meldung.text = Texte.t("notiz.zu_wenig_geld")
		return
	var text := Texte.t("notiz.neu_informant")
	if informant:
		Game.informant(target.id)
	else:
		Game.beobachte(target.id, erkenntnis)
		text = Texte.t("notiz.neu_beobachtet") % [int(GameData.BEOBACHTEN_STUNDEN), Texte.t("notiz." + erkenntnis)]
		if Game.aufgefallen(target.id):
			text += " " + Texte.t("notiz.bemerkt") % int(Game.heat)
	Game.save_game()
	if Game.game_over:
		main.go("town")
		return
	_refresh_all()
	_on_preview()
	_zeige_notiz(erkenntnis)
	_notizwand.meldung.text = text


## Uhrzeit und die Angaben der Ortskarte, die erst durch Ermitteln erscheinen.
func _refresh_wissen() -> void:
	_zeit_lbl.text = Texte.t("plan.tag_zeit") % [Game.day, Game.clock_text()]
	for c in _wissen_box.get_children():
		_wissen_box.remove_child(c)
		c.queue_free()
	_wissen_box.add_child(_l(Texte.t("plan.beutewert") % GameData.loot_text(target, Game.wert_stufe(target.id)), 13, Color(0.85, 0.88, 0.94)))
	if target.has("panel") and Game.kennt(target.id, "informant"):
		var aus := _alarm_aus_im_plan()
		_wissen_zeile(Texte.t("plan.alarm_sichert") % _gesichert_namen(target), Color(0.6, 0.85, 1.0))
		_wissen_zeile(Texte.t("grid.alarm_aus") if aus else Texte.t("grid.alarm_aktiv"), Color(0.6, 0.62, 0.68) if aus else Color(0.95, 0.5, 0.45))
	if str(target.get("karte_tuer", "")) != "":
		var da := Game.kennt(target.id, "informant")
		_wissen_zeile(Texte.t("plan.karte_da") if da else Texte.t("plan.karte_fehlt"), Color(0.6, 0.85, 0.6) if da else Color(0.95, 0.7, 0.4))


func _wissen_zeile(text: String, farbe: Color) -> void:
	var l := _l(text, 12, farbe)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wissen_box.add_child(l)


func _refresh_all() -> void:
	_refresh_wissen()
	_refresh_grid()
	_refresh_checklist()

func _refresh_grid() -> void:
	_grid.alles_bekannt = alles_bekannt()
	_grid.set_state(target, Game.wissen.get(target.id, []), plans, Game.team)
	var offen := Game.offen(target.id).size()
	_intel_label.text = "" if offen == 0 else Texte.t("plan.offene_fragen") % offen

## Tooltip am Namen in der Zeitleiste.
func _person_tip(id: String) -> String:
	var angaben := _person_angaben(id)
	return angaben + "\n" + Texte.t("plan.klick_wahl") if angaben != "" else ""

## Rolle, Fähigkeiten, Honorar, Etage und worauf die Person wartet.
func _person_angaben(id: String) -> String:
	for c in Game.team:
		if c.id != id:
			continue
		var parts: Array = []
		for k in c.skills:
			parts.append("%s %d %%" % [{"TECH": Texte.t("skill.technik"), "FORCE": Texte.t("skill.kampf"), "ELECTRONICS": Texte.t("skill.elektronik"), "FAHREN": Texte.t("skill.fahren")}.get(k, k), int(c.skills[k])])
		var role: String = Texte.t(str(c.get("role", "")))
		var etage := _crew_floor(id)
		var zeilen: Array = [c.name + ("  ·  " + role if role != "" else "") + ("  ·  " + etage if etage != "" else "")]
		zeilen.append(Texte.t("plan.faehig_tip") % ", ".join(parts))
		zeilen.append(Texte.t("org.honorar") % _fmt(int(c.get("fee", 0))) + " €")
		for act in plans.get(id, []):
			if str(act.get("t", "")) == "WARTE_AUF":
				zeilen.append(Texte.t("plan.wartet_auf") % Texte.t("ms." + str(act.get("ms", ""))))
		return "\n".join(zeilen)
	return ""

## Person auswählen (Name in der Zeitleiste, Klick auf die Figur im Grundriss oder Zahlentaste 1 bis 9).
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
	_markiere_person()
	_melde("")  # wer gewählt ist, zeigen Zeitleiste und Schrittliste; eine alte Meldung verschwindet

## Klick auf den Namen in der Zeitleiste: auswählen, ein zweiter Klick hebt die Auswahl auf.
func _on_name(id: String) -> void:
	if _active != id:
		_on_pick(id)
		return
	_active = ""
	_grid.selected_id = ""
	_markiere_person()
	_melde("")

func _markiere_person() -> void:
	_gantt.gewaehlt = _active
	_gantt.queue_redraw()
	_zeige_liste()

## Einschub: Schritte und Angaben der gewählten Person; ohne Person nur der Hinweis, eine zu wählen.
func _zeige_liste() -> void:
	_liste.visible = _zeilen_je_person.has(_active)
	_person_lbl.text = _person_angaben(_active) if _liste.visible else Texte.t("plan.keine_person")
	var zeilen: Array = _zeilen_je_person.get(_active, [])
	_einschub.setze_titel("schritte", "%s %d" % [Texte.t("plan.schritte"), zeilen.size()] if _liste.visible else Texte.t("plan.schritte"))
	if not _liste.visible:
		return
	_liste.zeige(_crew_name(_active), zeilen, _text_size)
	_folge_zeit(_playhead)

func _add(id: String, action: Dictionary) -> void:
	plans[id].append(action)
	_history.append(id)
	_vergiss_marke()  # die Liste rollt zum neuen Schritt

## Tab: nächste (Shift+Tab: vorige) Person im Team wählen.
func _cycle_pick(d: int) -> void:
	var n := Game.team.size()
	var idx := 0
	for i in range(n):
		if Game.team[i].id == _active:
			idx = i
	_on_pick(Game.team[posmod(idx + d, n)].id)

func _refresh_saved_list() -> void:
	if _ablage != null:
		_ablage.fuelle(_saved_for_target().map(func(e: Dictionary) -> String: return str(e.name)))

## Im Speicherfenster steht der zuletzt benutzte Name, sonst der nächste freie.
func _namensvorschlag() -> String:
	if _letzter_name != "":
		return _letzter_name
	return Texte.t("plan.planung_nr") % (_saved_for_target().size() + 1)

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
	_aktualisiere_nav()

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
	_letzter_name = nm
	_refresh_saved_list()
	_on_preview()
	_melde(Texte.t("plan.gespeichert") % nm)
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
func _load_plan(idx: int) -> void:
	var list := _saved_for_target()
	if idx < 0 or idx >= list.size():
		return
	var entry: Dictionary = list[idx]
	for c in Game.team:
		plans[c.id] = entry.plans.get(c.id, []).duplicate(true) if entry.plans.has(c.id) else []
	_letzter_name = str(entry.name)
	_on_changed()
	_melde(Texte.t("plan.geladen") % entry.name)

func _undo() -> void:
	if _history.is_empty():
		_melde(Texte.t("plan.nichts_zurueck"))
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
	_melde(Texte.t("plan.zurueckgenommen") % _crew_name(id))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and not _sel.is_empty():
		_waehle_ab()  # Esc hebt nur die Markierung auf
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Z and event.ctrl_pressed:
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
		_melde(Texte.t("plan.zuerst_person"))
		return
	_on_dropped(_active, kind)

func _refresh_checklist() -> void:
	for c in _checklist.get_children():
		c.queue_free()
	var has_door := Game.team.any(func(p): return plans[p.id].any(func(a): return a.t == "TOOL"))
	var items := [
		[Texte.t("plan.chk_fragen"), alles_bekannt()],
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
		_melde(Texte.t("plan.kein_werkzeug"))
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
	_ausruestung.zeige(res.get("states", {}))
	var fracht := _zuladung_luecke()
	var koennte := _koennte_zuladung()
	var luecke := _traglast_luecke()
	# Ausführung ist nur bereit, wenn die Planung ohne Fehler ist und Team und Fahrzeug stimmen
	# Die Kopfzeile wird bereit, sobald eine gespeicherte Planung alle im Auto zeigt (die Auswahl fragt dann nach)
	Game.ausfuehrung_cfg = cfg if _gespeichert_bereit() and not Game.team.is_empty() and Game.car_id != "" and not _sitze_zu_klein() else {}
	_aktualisiere_nav()
	_zeige_fahrzeug_hinweis(fracht, koennte, luecke)
	_warnungen = _warn_zeilen(res, fracht, koennte, luecke)
	_melde("")
	_zeige_status(res, fracht > 0.0 or luecke > 0.0 or _sitze_zu_klein())

## Kurze Meldung über den Warnungen; die Warnungen bleiben dabei stehen.
func _melde(text: String) -> void:
	var zeilen: Array = [text] if text != "" else []
	zeilen.append_array(_warnungen)
	if _warnungen.is_empty():
		zeilen.append("[color=gray]%s[/color]" % Texte.t("plan.keine_warnungen"))
	_preview.text = "\n".join(zeilen)
	_meldung.text = text
	var warnungen := _warnungen.size()
	_einschub.setze_titel("hinweise", Texte.t("plan.hinweise") + (" ⚠%d" % warnungen if warnungen > 0 else ""))

func _zeige_status(res: Dictionary, fahrzeug_problem: bool) -> void:
	var farbe: Color = {"ENTKOMMEN": Statuszeile.GUT, "ENTKOMMEN_HEISS": Statuszeile.WARNUNG}.get(res.status, Statuszeile.SCHLECHT)
	if _nichts_geplant() and not _sitze_zu_klein():
		_status.setze("urteil", Texte.t("plan.keine_aktionen"), Statuszeile.NEUTRAL)  # nichts geplant ist kein Fehler
	else:
		_status.setze("urteil", "%s – %s" % [_status_text(res.status), res.reason], farbe)
	_status_dauer(res)
	_status_gewinn(res)
	_status_beute(res, fahrzeug_problem)
	_status_laerm(res)
	var n := _problems.size()
	_status.setze("fehler", Texte.t("plan.st_fehler") % n if n > 0 else Texte.t("plan.st_keine_fehler"), Statuszeile.SCHLECHT if n > 0 else Statuszeile.GUT, "\n".join(_problems))

# Dauer gegen Polizei; beim Darüberfahren der laute Alarm und die Dauer je Person
func _status_dauer(res: Dictionary) -> void:
	var polizei := GameData.police_text(target, Game.kennt(target.id, "informant"))
	var zeilen: Array = [Texte.t("plan.polizei") % polizei]
	zeilen.append(Texte.t("plan.polizei_laut") % ["%d" % roundi(GameData.LAUT_MIN_S / 60.0), "%d" % roundi(GameData.LAUT_MAX_S / 60.0)])
	zeilen.append_array(_duration_lines(res))
	_status.setze("dauer", Texte.t("plan.st_dauer") % [Sim.clock(float(res.time)), polizei], Statuszeile.NEUTRAL, "\n".join(zeilen))

# Kontostand und Gewinn; beim Darüberfahren Kosten, Erlös, Fahndung, Wagen und Fahrer. Solange der Plan keine Beute
# zum Wagen bringt, stehen dort die Kosten statt eines Verlusts.
func _status_gewinn(res: Dictionary) -> void:
	var kosten := _kosten_aufteilung()
	var rest: int = Game.money - int(kosten.cost)
	_status.setze("konto", Texte.t("plan.st_konto") % GameData.geld(Game.money), Statuszeile.SCHLECHT if rest < 0 else Statuszeile.NEUTRAL, Texte.t("plan.konto_zeile") % [_fmt(kosten.cost), _fmt(rest)])
	var netto: int = _schaetzung(res) - int(kosten.cost)
	var zeilen: Array = [_team_kosten_zeile(res, kosten), Texte.t("plan.auszahlung_zeile") % [_fmt(_schaetzung(res)), int(res.heat)]]
	# Werte so genau wie links beim Beutewert: ohne Ermittlung 0 €, sonst ohne Informant nur als Spanne
	var stufe := Game.wert_stufe(target.id)
	zeilen.append(Texte.t("plan.ganze_beute") % [GameData.loot_text(target, stufe), GameData.wert_text(_erloes_aller_beute(), stufe)])
	if Game.car_id != "":
		zeilen.append(Game.auffaelligkeit_anzeige(Game.car_id))
	if not Game.driver.is_empty():
		zeilen.append(Texte.t("plan.fahrer_zeile") % [Game.driver.name, int(Game.driver.skills.get("FAHREN", 0))])
	if res.get("beute_mitgenommen", []).is_empty():
		_status.setze("gewinn", Texte.t("plan.st_nur_kosten") % _fmt(kosten.cost), Statuszeile.NEUTRAL, "\n".join(zeilen))
		return
	if stufe == 0:
		_status.setze("gewinn", Texte.t("plan.st_unbekannt") % _fmt(kosten.cost), Statuszeile.NEUTRAL, "\n".join(zeilen))
		return
	var text := Texte.t("plan.st_gewinn") % [("+" if netto >= 0 else "") + _fmt(netto)]
	_status.setze("gewinn", text, Statuszeile.GUT if netto >= 0 else Statuszeile.SCHLECHT, "\n".join(zeilen))

# Erlös laut Plan; wer die Beute nie beobachtet hat, kennt ihn nicht (0 €)
func _schaetzung(res: Dictionary) -> int:
	return int(res.schaetzung) if Game.wert_stufe(target.id) > 0 else 0

# Beutestücke des Gebäudes mit Wert, als [Wert, Art] für die Hehler-Rechnung
func _beute_posten() -> Array:
	return target.loot.filter(func(l): return not l.get("leer", false)).map(func(l): return [int(l.value), str(l.kat)])

func _erloes_aller_beute() -> int:
	return GameData.schaetzung(_beute_posten())

# Beute am Ende des Plans gegen die Zuladung; beim Darüberfahren Werte, Sitze und Traglast
func _status_beute(res: Dictionary, problem: bool) -> void:
	var frames: Array = res.get("frames", [])
	var traeger: Dictionary = {} if frames.is_empty() else frames.back().get("traeger", {})
	var lvl := Game.wert_stufe(target.id)
	var zuladung := float(res.get("car_zuladung", 0.0))
	var z := GameData.beute_zahlen(target, traeger)
	# Die Gesamtzahl kennt man erst nach dem Umsehen
	var text: String = Texte.t("plan.st_beute") % [z.genommen, z.anzahl, z.gewicht, int(zuladung)] if lvl >= 1 else Texte.t("plan.st_beute_ohne_zahl") % [z.genommen, z.gewicht, int(zuladung)]
	if Texte.sprache == "de":
		text = text.replace(".", ",")
	var zeilen: Array = [GameData.beute_text(target, traeger, lvl, GameData.vornamen(Game.team), zuladung)]
	if Game.car_id != "":
		zeilen.append(Texte.t("plan.wagen_sitze") % _sitze())
	if not Game.team.is_empty():
		zeilen.append(Texte.t("plan.traglast_zeile") % [_traglast_team(), _beute_gewicht()] if _beute_bekannt() else Texte.t("plan.traglast_zeile_ohne_beute") % _traglast_team())
	_status.setze("beute", text, Statuszeile.SCHLECHT if problem else Statuszeile.NEUTRAL, "\n".join(zeilen))

# Lautstärke: lauteste Aktion gegen die Grenze des Gebäudes (Original: Lärm löst den Alarm aus)
func _status_laerm(res: Dictionary) -> void:
	var peak: float = float(res.get("peak_loud", 0.0))
	var lim: float = float(res.get("max_volume", 0.0))
	if peak > LOUD_HINT_DB:
		_show_hint.call_deferred("laut")
	# Farbe UND Wort: die Bedeutung hängt nicht allein an der Farbe (Barrierefreiheit)
	var stufe := 0 if peak <= lim * 0.7 else (1 if peak <= lim else 2)
	var wort := Texte.t(["laerm.leise", "laerm.hoerbar", "laerm.alarm"][stufe])
	var farbe: Color = [Statuszeile.GUT, Statuszeile.WARNUNG, Statuszeile.SCHLECHT][stufe]
	_status.setze("laerm", "%d dB · %s" % [int(peak), wort], farbe, Texte.t("plan.lautstaerke") % [int(peak), wort, int(lim)])

## Zuladung des gewählten Fluchtwagens in kg, ganzzahlig für die Anzeige
func _zuladung() -> int:
	return int(GameData.CARS[Game.car_id].zuladung)

func _nichts_geplant() -> bool:
	return plans.values().all(func(plan: Array) -> bool: return plan.is_empty())

## Sitzzahl des gewählten Fluchtwagens
func _sitze() -> int:
	return int(GameData.CARS[Game.car_id].sitze)

# Auffällige Fehler und Fahrzeugprobleme im Planungsfenster: ein Hinweis, den man wegklicken muss (nur bei Änderung)
func _zeige_fahrzeug_hinweis(fracht: float, koennte: bool, luecke: float) -> void:
	var sitze := _sitze_zu_klein()
	var sig := "%s||%s||%s||%s||%s" % [str(fracht), str(koennte), str(luecke), str(sitze), "|".join(_problems)]
	var fracht_faellig := not _nichts_geplant() and (fracht > 0.0 or koennte or luecke > 0.0)  # vorher nur in den Hinweisen
	if sig != _gezeigt and (fracht_faellig or sitze or not _problems.is_empty()):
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

# Nur was Aufmerksamkeit braucht: Fahrzeug, Geld, offene Wege, Alarm, Überschneidungen und gescheiterte Schritte
func _warn_zeilen(res: Dictionary, fracht: float, koennte: bool, luecke: float) -> Array:
	var msgs: Array = []
	var rot := "[color=salmon]%s[/color]"
	var orange := "[color=orange]%s[/color]"
	if _sitze_zu_klein():
		msgs.append(rot % (Texte.t("plan.sitze_zu_klein") % [Game.team.size(), _sitze()]))
	if fracht > 0.0:
		msgs.append(rot % (Texte.t("plan.zuladung_passt_nicht") % [_beute_gewicht(), _zuladung()]))
	elif koennte:
		msgs.append(orange % (Texte.t("plan.zuladung_vielleicht") % _zuladung()))
	if luecke > 0.0:
		msgs.append(rot % (Texte.t("plan.traglast_passt_nicht") % [_traglast_team(), _beute_gewicht(), luecke]))
		if _zweite_person_reicht():
			msgs.append(orange % Texte.t("plan.traglast_zweite_person"))
	msgs.append_array(_geld_warnungen(res))
	# Unfertige Planung: nur ein Hinweis, kein Popup (der Plan ist ja noch nicht fertig)
	for hinweis in _nicht_am_wagen():
		msgs.append(orange % hinweis)
	# Alarm durch Sensor oder Lärm: der auslösende Melder wird genannt
	if str(res.get("alarm_source", "")) != "":
		msgs.append(rot % ("⚠ " + (Texte.t("sim.alarm") % [res.alarm_source, float(res.get("alarm_time", 0.0))]).split(" Police", 1)[0]))
	for line in res.get("ueberschneidung_zeilen", []):
		msgs.append(orange % (Texte.t("plan.ueberschneidung") % str(line)))
	# Gleiche Meldungen nur einmal, mit Anzahl
	var anzahl := {}
	for problem in _problems:
		anzahl[problem] = int(anzahl.get(problem, 0)) + 1
	var nr := 0
	for problem in anzahl:
		var mal := "  (%d×)" % anzahl[problem] if anzahl[problem] > 1 else ""
		msgs.append(rot % ("[url=%d]✗ %s%s[/url]" % [nr, problem, mal]))
		nr += 1
	return msgs

func _geld_warnungen(res: Dictionary) -> Array:
	var kosten: int = _kosten_aufteilung().cost
	var msgs: Array = []
	var geld := Game.geldhinweis(kosten)
	if geld != "":
		msgs.append("[color=salmon]%s[/color]" % geld)
	# Nur wenn der Spieler die Beute kennt: sonst verriete die Warnung den Wert
	# Ohne eingeplante Beute zählt, was das Gebäude überhaupt einbringen kann
	var erloes: int = _erloes_aller_beute() if res.get("beute_mitgenommen", []).is_empty() else int(res.schaetzung)
	if GameData.verlustgefahr(erloes, kosten) and Game.wert_stufe(target.id) > 0:
		msgs.append(Texte.t("plan.honorar_warnung"))
	return msgs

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
	var net: int = _schaetzung(res) - int(kosten.cost)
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
		_gantt.zwei[c.id] = plans[c.id].map(_zweizeilig)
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
	_problem_orte = {}
	_grid.set_planned_obj(res.get("states", {}))
	var schritte: Array = _schritte(res)
	_baue_kanban(schritte)
	for s in schritte:
		# Volumen-Fehler entfallen, wenn alles bekannt ist: dann warnt der Hinweis zum Fluchtwagen vorab
		if s.fehler != "" and not (_zuladung_luecke() > 0.0 and "Fluchtwagen" in s.fehler):
			_merke_problem(s)
	_zeige_personen(schritte)

## Fehler eines Schritts ohne den doppelten Namen („Teodor: Teodor Vance steht …“), mit dem Ort für den Sprung.
func _merke_problem(s: Dictionary) -> void:
	var fehler := str(s.fehler)
	for c in Game.team:
		if c.id == s.id and fehler.begins_with(c.name + " "):
			fehler = fehler.trim_prefix(c.name + " ")
			fehler = fehler.left(1).to_upper() + fehler.substr(1)
	var text := "%s %s: %s" % [Sim.clock(s.start), s.who, fehler]
	_problems.append(text)
	if not _problem_orte.has(text):
		_problem_orte[text] = [s.id, int(s.i), float(s.start)]

## Klick auf einen Fehler in den Hinweisen: Person wählen, Zeitpunkt und Schritt zeigen (Löschen steht dann bereit).
func _zeige_problem(meta: Variant) -> void:
	var nr := int(str(meta))
	if nr < 0 or nr >= _problem_orte.size():
		return
	var ort: Array = _problem_orte.values()[nr]
	_setze_person(ort[0])
	_seek(ort[2])
	_select_step(ort[0], ort[1])
	_hervorheben(ort[0], ort[1])

## Je Person die Schrittliste und, rechts in ihrer Zeile, ob und wann sie im Auto sitzt.
func _zeige_personen(schritte: Array) -> void:
	var listen := {}
	var status := {}
	for c in Game.team:
		var zeilen: Array = []
		var ende := 0.0
		for s in schritte:
			if s.id != c.id:
				continue
			ende = maxf(ende, float(s.end))
			var nachsatz := "  ✗" if s.fehler != "" else ("  → %s" % s.ergebnis if s.ergebnis != "" else "")
			zeilen.append({"i": int(s.i), "von": float(s.start), "bis": float(s.end), "fehler": s.fehler != "", "aenderbar": str(plans[c.id][int(s.i)].t) == "WAIT", "text": "%s–%s  %s%s" % [Sim.clock(s.start), Sim.clock(s.end), s.text, nachsatz]})
		listen[c.id] = zeilen
		if _endet_am_wagen(plans[c.id]):
			status[c.id] = {"text": Texte.t("plan.person_im_auto") % Sim.clock(ende), "color": Color(0.55, 0.9, 0.55)}
		else:
			status[c.id] = {"text": Texte.t("plan.person_offen"), "color": Color(1.0, 0.65, 0.3)}
	_zeilen_je_person = listen
	_gantt.set_status(status)
	_zeige_liste()
	var vorher := _schrittzahl
	# Gezählt wird der Plan: auch ein Plan, den die Vorschau abbricht, hat Schritte
	_schrittzahl = plans.values().reduce(func(summe: int, plan: Array) -> int: return summe + plan.size(), 0)
	if vorher == 0 and _schrittzahl > 0:
		_einschub.zeige("schritte")
		_zeit_kopf.button_pressed = true

func _on_play() -> void:
	_einf_ereignis("zeitleiste")
	_grid.follow = true  # beim Abspielen der gewählten Person folgen
	if _playhead >= float(_slider.max_value):
		_playhead = 0.0
	_playing = not _playing
	_play_until = -1.0
	_play_btn.text = Texte.t("plan.pause") if _playing else Texte.t("plan.abspielen")
	_zeige_marke()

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

## Hinterlegt den Knopf der Etage, die der Grundriss gerade zeigt (ohne eine: „Alle Etagen“).
func _markiere_etage() -> void:
	if _etagen_knoepfe.is_empty():
		return
	var alle := _etagen_knoepfe.size() - 1
	var idx: int = alle if _grid.alle_etagen or _grid._active_floor_idx() < 0 else _grid._active_floor_idx()
	if idx == _etage_markiert:
		return
	_etage_markiert = idx
	for i in _etagen_knoepfe.size():
		UI.markiere(_etagen_knoepfe[i], i == idx)

func _process(delta: float) -> void:
	_markiere_etage()  # die Etage folgt der Person, auch beim Abspielen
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
	if frames.is_empty():
		return
	_grid.show_end = not _playing
	_grid.set_frame(fr, _res.get("noise", []))
	_folge_etage(fr)
	_gantt.set_playhead(t)
	_folge_zeit(t)
	_time_lbl.text = Sim.clock(t)   # keine Gesamtzeit: die Dauer richtet sich nach den Personen, nur die Polizei setzt eine Grenze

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
	if not alles_bekannt():
		box.add_child(_l(Texte.t("plan.offene_fragen") % Game.offen(target.id).size(), 13, Color(1.0, 0.6, 0.48)))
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
	var ex: Dictionary = GameData.BEISPIELPLAENE.get(Game.target_id, GameData.BEISPIELPLAENE.kuriositaet)
	for id in plans:  # wer im Beispiel keine Aufgabe hat, steigt nur ein: sonst bliebe die Person zurück
		plans[id] = ex.get(id, [{"t": "MOVE", "to": "fluchtwagen", "board": true}]).duplicate(true)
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
		return
	var erste_neue: int = plans[_active].size()
	if act.has("approach"):
		# Erst von der gegenüberliegenden Seite kommen, dann auf das Ziel zugehen (Blickrichtung)
		_add(_active, {"t": "MOVE", "cell": act.approach})
		act.erase("approach")
	_add(_active, act)
	_on_changed()
	_watch_last(_active, erste_neue)
