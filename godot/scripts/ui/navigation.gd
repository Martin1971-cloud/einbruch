class_name Navigation
extends RefCounted
## Die eine Navigationsleiste für alle Fenster: gleiche Knöpfe, gleiche Reihenfolge, gleiche Stelle.
## Das aktive Fenster ist hervorgehoben. Ausführung ist nur mit einer gültigen Planung anklickbar.
## Während der Ausführung sind nur Pause und Beenden erlaubt.

## Die Leiste mit einer feinen Trennlinie darunter: trennt sie von jedem Fensterinhalt, überall gleich.
## team_zahl: Anzahl für die Kopfzeile. -1 nimmt das bestätigte Team (Game.team); der Organisationsbildschirm gibt die Live-Auswahl mit.
static func leiste(main: Node, aktiv: String, ausfuehrung_extra: Array = [], team_zahl: int = -1, ziel_id: String = "") -> PanelContainer:
	var panel := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.border_width_bottom = 2
	st.border_color = Color(0.97, 0.82, 0.42, 0.55)
	st.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", st)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(_zeile(main, aktiv, ausfuehrung_extra))
	if Game.target_id != "":
		box.add_child(_vorhaben_zeile(team_zahl, ziel_id))
	panel.add_child(box)
	return panel


## Eine Leiste am selben Platz durch eine neue ersetzen (Ziel, Team oder Plan haben sich geändert).
static func ersetze(alt: Control, neu: Control) -> Control:
	var box := alt.get_parent()
	box.add_child(neu)
	box.move_child(neu, alt.get_index())
	box.remove_child(alt)
	alt.queue_free()
	return neu


## Kopfzeile „Vorhaben“: das Ziel als goldenes Schild, daneben Team, Wagen und Stand der Vorbereitung.
static func _vorhaben_zeile(team_zahl: int, ziel_id: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	# Die Ausführung nennt ihr eigenes Gebäude; sonst gilt die Zielwahl.
	var ziel: String = Texte.t(GameData.TARGETS[ziel_id if ziel_id != "" else Game.target_id].name)
	var wagen := Texte.t(GameData.CARS[Game.car_id].name) if Game.car_id != "" else Texte.t("vorhaben.kein_wagen")
	var anzahl := Game.team.size() if team_zahl < 0 else team_zahl
	row.add_child(_ziel_schild(ziel))
	row.add_child(UI.label(Texte.t("vorhaben.zeile") % [anzahl, wagen], 13, Color(0.8, 0.84, 0.9)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var status := vorhaben_status()
	row.add_child(UI.label(Texte.t(status.text), 12, status.farbe))
	return row


## Stand des Vorhabens: Vorbereitung offen (Team oder Wagen fehlt), planbar (Team und Wagen da), ausführbar (eine gespeicherte Planung bringt alle ins Auto).
static func vorhaben_status() -> Dictionary:
	if Game.team.is_empty() or Game.car_id == "":
		return {"text": "vorhaben.offen", "farbe": Color(0.95, 0.6, 0.3)}
	for e in Game.saved_plans.get(Game.target_id, []):
		var alle := true
		for c in Game.team:
			var pl: Array = e.plans.get(c.id, [])
			if pl.is_empty() or not bool(pl[-1].get("board", false)):
				alle = false
		if alle:
			return {"text": "vorhaben.bereit", "farbe": Color(0.55, 0.9, 0.55)}
	return {"text": "vorhaben.planbar", "farbe": Color(0.97, 0.82, 0.42)}


static func _ziel_schild(ziel: String) -> PanelContainer:
	var schild := PanelContainer.new()
	schild.name = "Zielschild"
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.89, 0.71, 0.35)
	st.set_corner_radius_all(6)
	st.content_margin_left = 12
	st.content_margin_right = 12
	schild.add_theme_stylebox_override("panel", st)
	var l := UI.label(Texte.t("vorhaben.ziel") % ziel, 16, Color(0.1, 0.08, 0.05))
	l.name = "Zieltext"
	schild.add_child(l)
	return schild


static func _zeile(main: Node, aktiv: String, ausfuehrung_extra: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UI.label(Texte.t("app.titel"), 22, Color(0.97, 0.82, 0.42)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	if aktiv == "ausfuehrung":
		for c in ausfuehrung_extra:
			row.add_child(c)
		row.add_child(UI.button(Texte.t("menue.beenden"), func(): Optionen.beenden_frage(main, true), 110))
		return row
	row.add_child(_knopf(aktiv, "stadt", Texte.t("nav.stadt"), func(): main.go("town"), 100))
	row.add_child(_knopf(aktiv, "organisation", Texte.t("nav.organisation"), func(): main.go("organisation"), 130))
	row.add_child(_knopf(aktiv, "planung", Texte.t("nav.planung"), func(): main.go("planner"), 100))
	# Ausführung ist hervorgehoben, sobald die Planung gültig ist (sonst wirkt sie wie ein gewöhnlicher Knopf)
	var bereit: bool = not Game.ausfuehrung_cfg.is_empty()
	var ausf: Button
	if aktiv == "ausfuehrung" or bereit:
		ausf = UI.primary(Texte.t("nav.ausfuehrung"), func(): _ausfuehren(main), 110)
	else:
		ausf = UI.button(Texte.t("nav.ausfuehrung"), func(): _ausfuehren(main), 110)
	ausf.disabled = not bereit
	row.add_child(ausf)
	row.add_child(_knopf(aktiv, "journal", Texte.t("nav.journal"), func(): main.open_journal(), 120))
	row.add_child(_knopf(aktiv, "lexikon", Texte.t("nav.lexikon"), func(): main.open_lexikon(), 120))
	row.add_child(_knopf(aktiv, "optionen", Texte.t("nav.optionen"), func(): main.open_optionen(), 130))
	row.add_child(_knopf(aktiv, "speichern", Texte.t("nav.speichern"), func(): main.open_slots(), 150))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp2)
	row.add_child(UI.button(Texte.t("menue.beenden"), func(): Optionen.beenden_frage(main, true), 110))
	return row

## Der Planer entscheidet selbst (Auswahl des Plans); sonst startet die gültige Planung direkt.
static func _ausfuehren(main: Node) -> void:
	if main.current.has_method("ausfuehren"):
		main.current.ausfuehren()
	else:
		main.go("execution", {"config": Game.ausfuehrung_cfg})


static func _knopf(aktiv: String, id: String, text: String, cb: Callable, min_w: int) -> Button:
	if aktiv == id:
		return UI.primary(text, cb, min_w)
	return UI.button(text, cb, min_w)
