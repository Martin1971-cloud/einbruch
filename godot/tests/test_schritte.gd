extends SceneTree
## Prüft das Datenmodell des Ablaufplans: jeder Simulationsschritt erscheint genau einmal, zeitlich sortiert, mit Person.
## Aufruf: godot --headless --path . --script res://tests/test_schritte.gd
var _fails := 0
var _frames := 0
var _main: Node
var _G: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _finde(n: Node, klasse: String) -> Array:
	var out: Array = []
	if n.get_class() == klasse:
		out.append(n)
	for c in n.get_children():
		out.append_array(_finde(c, klasse))
	return out


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_richte_team_ein()
	elif _frames == 6:
		_pruefe_plan()
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false


## Spielstand für den Beispielplan: Kiosk, Teo im Team, Limousine.
func _richte_team_ein() -> void:
	_G = root.get_node("/root/Game")
	_G.reset()
	_G.setze_ermittlung("kiosk", 1)
	for tid in GameData.TOOLS:
		_G.tools_owned[tid] = true
	_G.target_id = "kiosk"
	_G.team = []
	for c in GameData.CREW:
		if c.id == "teo":
			var d: Dictionary = c.duplicate(true)
			d["gear"] = []
			_G.team.append(d)
	_G.gear_owned["gloves"] = true  # ohne Kleidung gibt es keine Zeile je Person
	_G.car_id = "limo"
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_main.go("planner")


## Alle Prüfungen am Beispielplan. Die Reihenfolge bestimmt die Ausgabe.
func _pruefe_plan() -> void:
	var p = _main.current
	_check(p._status.felder.urteil.text == Texte.t("plan.keine_aktionen"), "Ohne Schritt meldet die Kopfzeile keinen Abbruch (%s)" % p._status.felder.urteil.text)
	p._on_example()
	var res: Dictionary = p._res
	var schritte: Array = p._schritte(res)
	_pruefe_schritte_daten(schritte, res)
	print("Balken")
	_check(p._zweizeilig({"t": "WAIT", "sec": 10.0}) == [Texte.t("kurz.warten"), "10 s"], "Der Balken nennt in zwei Zeilen Tätigkeit und Dauer")
	_check(p._gantt.zwei.teo.size() == p.plans.teo.size() and p._gantt._rh() >= 40.0, "Jede Aktion hat ihre zwei Zeilen, die Zeile ist hoch genug")
	print("Auswahl")
	var erster = schritte[0]
	p._select_step(erster.id, int(res.segments[erster.id][0].i))
	_check(p._detail_btn.visible, "„Ab hier löschen“ ist nach der Auswahl sichtbar")
	_pruefe_liste(p, schritte, res)
	_pruefe_kanban(p, schritte)
	_pruefe_vorbedingungen(schritte)
	_pruefe_meilensteine(p, res)
	print("Probelauf")
	var probe: String = p._probelauf(p.plans)
	_check(probe == p._status_text("ENTKOMMEN"), "Probelauf des Beispielplans meldet Entkommen (%s)" % probe)


## Der Einschub lässt sich wegschieben; am Rand bleiben die Namen der Karten, ein Schritt holt ihn zurück.
func _pruefe_einschub(p) -> void:
	_check(p._einschub.visible and p._einschub.register.aktiv == "schritte", "Ein gewählter Schritt zeigt die Schritte")
	_check(not p._einschub.rand.visible, "Offen stehen die Namen nicht doppelt am Rand")
	p._grid._layout()
	var rand_rechts: float = p._grid._origin.x + p._grid._bounds().end.x * p._grid._cw
	_check(rand_rechts <= p._grid.size.x - p.EINSCHUB_W + 1.0, "Der offene Einschub verdeckt nichts vom Grundriss")
	p._melde(Texte.t("plan.gespeichert") % "A")
	_check(p._meldung.get_parsed_text().contains("A") and not p._meldung.get_parsed_text().contains("["), "Die Meldung zeigt Farbe statt Farbbefehlen")
	p._einschub.zu_knopf.pressed.emit()
	_check(not p._einschub.visible and p._einschub.rand.visible, "Weggeschoben bleibt die Randleiste")
	p._einschub.rand.get_child(0).pressed.emit()
	_check(p._einschub.visible and p._einschub.register.aktiv == "schritte", "Ein Klick am Rand holt die Schritte zurück")
	_check(p._ausruestung.namen.teo.tooltip_text.contains("Teodor") and p._ausruestung.namen.teo.tooltip_text.contains("%"), "Die Angaben zur Person stehen beim Zeigen auf den Namen")
	p._einschub.zeige("schritte")


## Jeder Balken, auch ein sehr kurzer, lässt sich anklicken und zeigt beim Darüberfahren seinen Text.
func _pruefe_kurze_balken(g, segs: Array, mitte: float) -> void:
	var alle := true
	for sg in segs:
		var p := Vector2((g._x(float(sg.start)) + g._x(float(sg.end))) * 0.5, mitte)
		alle = alle and g._schritte_bei(p).any(func(t): return t.i == sg.i) and g._get_tooltip(p) != ""
	_check(alle, "Jeder Balken ist mit der Maus zu treffen")
	var kurz := Vector2(g._label_w() + 200.0, mitte)
	g.segments = {"teo": [{"i": 0, "t": "OPEN", "start": 0.0, "end": 0.0}, {"i": 1, "t": "OPEN", "start": 0.0, "end": 0.0}]}
	kurz.x = g._x(0.0) + 4.0
	g.hervor = {}
	var erster: int = g._schritt_bei(kurz)
	g.hervor = {"id": "teo", "i": erster}
	_check(erster >= 0 and g._schritt_bei(kurz) >= 0 and g._schritt_bei(kurz) != erster, "Übereinanderliegende Schritte sind nacheinander wählbar")


## Jeder Simulationsschritt ist genau einmal drin, zeitlich sortiert, mit Person.
func _pruefe_schritte_daten(schritte: Array, res: Dictionary) -> void:
	var anzahl := 0
	for c in _G.team:
		anzahl += res.segments.get(c.id, []).size()
	print("Schritte")
	_check(schritte.size() == anzahl, "jeder Simulationsschritt ist genau einmal drin (%d von %d)" % [schritte.size(), anzahl])
	var sortiert := true
	for i in range(1, schritte.size()):
		if schritte[i].start < schritte[i - 1].start:
			sortiert = false
	_check(sortiert, "zeitlich sortiert")
	_check(schritte.size() > 0 and schritte[0].who == "Teodor", "Person steht im Schritt (%s)" % str(schritte[0].who) if schritte.size() > 0 else "keine Schritte")
	_check(schritte.size() > 0 and str(schritte[0].text) != "", "jeder Schritt hat einen Text")


## Schrittliste der gewählten Person neben dem Grundriss; kurze Balken sind mit der Maus zu treffen.
func _pruefe_liste(p, _schritte: Array, res: Dictionary) -> void:
	print("Liste")
	p._refresh_timeline(res)
	_check(p._gantt.status.has("teo"), "Zeile der Person sagt, ob sie im Auto ankommt")
	p._gantt.size = Vector2(1200, 300)
	var mitte: float = p._gantt._row_y(0) + p._gantt._rh() * 0.5
	p._active = ""
	p._markiere_person()
	_check(not p._liste.visible, "Ohne gewählte Person gibt es keine Liste")
	_klick(p._gantt, Vector2(60, mitte))
	_check(p._active == "teo" and p._gantt.gewaehlt == "teo", "Klick auf den Namen wählt die Person")
	_check(p._liste.visible and p._liste.eintraege.size() == res.segments.teo.size(), "Die Liste zeigt jeden Schritt der Person")
	p._liste.eintraege[1].pressed.emit()
	_check(int(p._sel.i) == int(res.segments.teo[1].i) and p._detail_btn.visible, "Klick auf eine Zeile wählt den Schritt")
	_pruefe_einschub(p)
	_pruefe_kurze_balken(p._gantt, res.segments.teo, mitte)
	_klick(p._gantt, Vector2(60, mitte))
	_check(p._active == "" and not p._liste.visible, "Zweiter Klick hebt die Auswahl auf")

	p._on_preview()
	for name in Statuszeile.FELDER:
		_check(p._status.felder[name].text != "", "Statuszeile füllt das Feld %s" % name)
	_check(not p._status.felder["gewinn"].tooltip_text.contains("[b]"), "Tooltip ohne Auszeichnung")
	p._setze_person("teo")
	_check(not p._preview.text.contains("Teodor Vance"), "Die Auswahl steht nicht noch einmal in den Hinweisen")
	var warnungen: String = p._preview.text
	p._melde("Testmeldung")
	_check(p._preview.text.begins_with("Testmeldung") and p._preview.text.ends_with(warnungen), "Meldung lässt die Warnungen stehen")
	_check(_haken(p, 1) == false, "Mit offenen Fragen ist „Alle Fragen geklärt“ nicht abgehakt")
	_check(_haken(p, 2) == true, "Mit allen Erkenntnissen ist „Alle Fragen geklärt“ abgehakt")

	p._problems = []
	p._problem_orte = {}
	p._merke_problem({"id": "teo", "i": 0, "who": "Teodor", "start": 3.0, "fehler": "Teodor Vance steht nicht vor der Beute."})
	_check(p._problems[0].ends_with("Teodor: Steht nicht vor der Beute."), "Fehlertext nennt den Namen nur einmal (%s)" % p._problems[0])
	p._active = ""
	p._zeige_problem("0")
	_check(p._active == "teo" and p._sel == {"id": "teo", "i": 0}, "Klick auf den Fehler wählt Person und Schritt")

	var ohne_ort: String = p._describe({"t": "MOVE", "cell": [5, 4]})
	_check(ohne_ort.begins_with(Texte.t("res.geht_ort") % "") and not ohne_ort.contains("["), "Gehen auf ein Feld nennt die Lage, keine Koordinaten (%s)" % ohne_ort)
	_check(p._lage(Vector2i(0, 5)) == Texte.t("ort.draussen"), "Feld außerhalb der Mauern heißt draußen (%s)" % p._lage(Vector2i(0, 5)))
	var vorplatz: Vector2i = Sim._v2i(p.target.points.aussen_eingang)
	_check(p._ist_draussen(vorplatz) and p._vorbedingung({"t": "MOVE", "to": "aussen_eingang"}) == "", "Der Weg zum Eingang braucht keine offene Tür")
	var beute: Dictionary = p.target.loot[0]
	_check(p._lage(Sim._v2i(beute.pos) + Vector2i(1, 0)).contains(Texte.t(beute.name)) or p._lage(Sim._v2i(beute.pos) + Vector2i(1, 0)).begins_with(Texte.t("ort.bei") % ""), "Neben der Beute steht „bei …“")


func _haken(p, stufe: int) -> bool:
	root.get_node("/root/Game").setze_ermittlung(p.target.id, stufe)
	for alt in p._checklist.get_children():
		p._checklist.remove_child(alt)
		alt.queue_free()
	p._refresh_checklist()
	return p._checklist.get_child(0).get_child(1).text == "✓"


func _klick(ziel: Control, ort: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = ort
	ziel._gui_input(ev)


## Phasen-Ansicht (Kanban) und Zeitleiste mit ihren Knöpfen.
func _pruefe_kanban(p, schritte: Array) -> void:
	print("Kanban")
	p._phasen_btn.button_pressed = true
	_check(p._kanban.visible and not p._gantt.visible, "Phasen-Knopf zeigt nur die Phasen")
	p._zeit_btn.button_pressed = true
	_check(p._gantt.visible and not p._kanban.visible, "Zeitleisten-Knopf zeigt nur die Zeitleiste")
	_check(p._kanban.get_child_count() == 4, "vier Phasen-Spalten")
	var karten := 0
	for spalte in p._kanban.get_children():
		karten += _finde(spalte, "Button").size()
	_check(karten == schritte.size(), "jeder Schritt ist genau eine Karte (%d von %d)" % [karten, schritte.size()])
	var phasen := {}
	for sch in schritte:
		phasen[sch.phase] = true
	_check(phasen.has("eingang") and phasen.has("beute") and phasen.has("flucht"), "Schritte verteilen sich auf Eingang, Beute und Flucht")


## Schritte ins Gebäude zeigen die Vorbedingung, Schritte draußen nicht.
func _pruefe_vorbedingungen(schritte: Array) -> void:
	print("Vorbedingungen")
	var mit_vorbedingung := 0
	for sch in schritte:
		if str(sch.text).contains("braucht:"):
			mit_vorbedingung += 1
	_check(mit_vorbedingung > 0, "Schritte ins Gebäude zeigen die Vorbedingung Haupttür offen (%d)" % mit_vorbedingung)
	var draussen_ohne := true
	for sch in schritte:
		if str(sch.text).begins_with("Gehen nach Außen") and str(sch.text).contains("braucht:"):
			draussen_ohne = false
	_check(draussen_ohne, "Schritte draußen brauchen keine Tür")


## Meilensteine: Haupttür offen, alle im Auto, gültige Zeiten.
func _pruefe_meilensteine(p, res: Dictionary) -> void:
	print("Meilensteine")
	var ms: Array = p._meilensteine(res)
	var namen: Array = []
	for m in ms:
		namen.append(str(m.text))
	_check(namen.has(Texte.t("ms.tuer_offen")), "Meilenstein Haupttür offen ist gesetzt")
	_check(namen.has(Texte.t("ms.alle_im_auto")), "Meilenstein alle im Auto ist gesetzt, wenn alle einsteigen")
	var zeiten_ok := true
	for m in ms:
		if float(m.t) < 0.0:
			zeiten_ok = false
	_check(zeiten_ok, "Meilensteine haben gültige Zeiten")
