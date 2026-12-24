class_name Sim
extends SimAktionen
## Ausführungslogik eines Einbruchs: Aufbau, Ablauf (step), Ergebnis und Planungsvorschau.
## Ohne Darstellung, deterministisch. Die Regeln liegen in den Grundklassen (sim_karte, sim_wachen, sim_aktionen).


static func create(target: Dictionary, team: Array, plans: Dictionary, car_cfg: Dictionary, karte := false) -> Sim:
	var s := Sim.new()
	s._setup(target, team, plans, car_cfg)
	s.karte = karte
	return s


## Richtung, in die der Fluchtwagen vom Einstieg weg steht: vom Gebäudemittelpunkt zum Einstieg.
static func wagen_richtung(target: Dictionary) -> Vector2:
	var map: Array = target.map
	var w := float(String(map[0]).length())
	var h := float(map.size())
	var ex := _v2i(target.points.fluchtwagen)
	var out := Vector2(signf(float(ex.x) - w * 0.5), signf(float(ex.y) - h * 0.5))
	if absf(out.x) >= absf(out.y):
		return Vector2(out.x, 0.0)
	return Vector2(0.0, out.y)


## Startfelder der Einbrecherinnen am Fluchtwagen: je Person ein begehbares Feld, möglichst nah am Einstieg.
## Die Felder auf der Linie des Wagens bleiben frei, weil dort die Limousine steht.
## Reicht der Platz nicht, stehen die übrigen auf dem Einstieg.
static func start_cells(target: Dictionary, anzahl: int) -> Array:
	var s := Sim.new()
	s._setup(target, [], {}, {"eta": 0.0})
	return s._start_felder(target, anzahl)


## Startfelder dieses Aufbaus, siehe start_cells().
func _start_felder(target: Dictionary, anzahl: int) -> Array:
	var einstieg := escape_cell
	var richtung := wagen_richtung(target)
	var out: Array = []
	for r in range(1, 4):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r or out.size() >= anzahl:
					continue
				var feld := einstieg + Vector2i(dx, dy)
				var vor := float(dx) * richtung.x + float(dy) * richtung.y
				var quer := float(dx) * richtung.y + float(dy) * richtung.x
				var im_wagen := vor >= 1.0 and vor <= 4.0 and is_zero_approx(quer)
				if not im_wagen and passable_f(center_i(feld)):
					out.append(feld)
	while out.size() < anzahl:
		out.append(einstieg)
	return out

func _setup(target: Dictionary, team: Array, plans: Dictionary, car_cfg: Dictionary) -> void:
	target_name = Texte.t(target.name)
	max_volume = float(target.get("max_volume", 30.0))
	var pol := GameData.polizei(str(target.get("id", "")))
	police_base = float(pol["zeit"])
	police_reaktion = float(pol["reaktion_s"])
	police_fahrt = float(pol["fahrt_s"])
	rng.seed = 4711  # fester Seed: Vorschau und Ausführung laufen gleich
	map = target.map
	h = map.size()
	w = String(map[0]).length()
	if target.has("fine"):
		use_fine = true
		_paint_fine(fine_spec(target))
	else:
		_upscale_map()
	for k in target.points:
		points[k] = _v2i(target.points[k])
	escape_cell = points.get("fluchtwagen", Vector2i.ZERO)
	_lege_tueren_an(target)
	_lege_treppen_an(target)
	_lege_sicherung_an(target)
	_lege_beute_an(target)
	_lege_wachen_an(target)
	_lege_team_an(team, plans, target)
	_setze_fluchtwagen(car_cfg, target)
	_build_door_tiles()
	_baue_aussenbereich()
	_log(Texte.t("sim.start"))
	# Sitzgrenze wie im Planer: mehr Personen als Sitze im Fluchtwagen lassen den Einbruch nicht zu
	var sitze := int(car_cfg.get("sitze", team.size()))
	if team.size() > sitze:
		_end("ABBRUCH", Texte.t("end.sitze") % [team.size(), sitze])

func _lege_tueren_an(target: Dictionary) -> void:
	for d in target.doors:
		var p := _v2i(d.pos)
		var sicher := bool(d.get("sicher", false))
		doors[p] = {"id": d.id, "name": Texte.t(d.name), "res": float(d.res), "cplx": float(d.cplx), "destroyed": false, "locked": bool(d.get("locked", true)), "kind": str(d.get("kind", "tuer")), "sicher": sicher}
		if use_fine and sicher:
			versiegle_fenster(p)

func _lege_treppen_an(target: Dictionary) -> void:
	for pair in target.get("treppen", []):
		var sa := Vector2i(int(pair[0]), int(pair[1]))
		var sb := Vector2i(int(pair[2]), int(pair[3]))
		stairs[sa] = sb
		stairs[sb] = sa

# Gesicherte Türen und Fenster, Alarmpanel, Sensoren und die übrige Sicherung des Gebäudes.
func _lege_sicherung_an(target: Dictionary) -> void:
	gesichert = target.get("gesichert", [])
	karte_tuer = str(target.get("karte_tuer", ""))
	patrol_mittel = GameData.patrol_mittel_s(target)
	hauptweg = target.get("hauptweg", [])
	if target.has("panel"):
		panel = {"id": target.panel.id, "name": Texte.t(target.panel.name), "pos": _v2i(target.panel.pos), "res": float(target.panel.res), "cplx": float(target.panel.cplx), "bypassed": false}
	for s in target.sensors:
		sensors.append({"name": Texte.t(s.name), "pos": _v2i(s.pos), "threshold": float(s.threshold), "verzoegerung": float(s.verzoegerung), "active": true})

func _lege_beute_an(target: Dictionary) -> void:
	for l in target.loot:
		if not use_fine:
			_case_cells[_v2i(l.pos)] = true   # ohne feinen Grundriss blockiert die Vitrine ihr ganzes Feld
		var offen: bool = bool(l.get("open", false)) or bool(l.get("wall", false))  # an der Wand hängt es frei
		loot[l.id] = {"id": l.id, "key": str(l.name), "name": Texte.t(l.name), "pos": _v2i(l.pos), "value": int(l.value), "kat": str(l.kat), "weight": float(l.weight), "state": "ROOM", "carrier": "", "opened": offen, "locked": not offen, "wall": bool(l.get("wall", false)), "leer": bool(l.get("leer", false))}
		loot_order.append(l.id)

func _lege_wachen_an(target: Dictionary) -> void:
	for g in target.guards:
		var st := _v2i(g.start)
		var route: Array = []
		for r in g.route:
			route.append(_v2i(r))
		guards.append({
			"id": g.id, "name": Texte.t(g.name), "type": g.type, "bild": g.bild, "kampf": float(g.get("kampf", 0)),
			"pos": center(st), "route": route, "wp": 0, "path": [], "dwell": 0.0,
			"dwell_sec": float(g.dwell), "state": "PATROL", "suspicion": 0.0,
			"vision": float(g.vision), "hearing": float(g.hearing), "reaction": float(g.reaction), "effizienz": float(g.effizienz),
			"facing": Vector2(1, 0), "target": Vector2i(-1, -1), "inv_arrived": false, "inv_timer": 0.0, "seen": false,
		})
	for g2 in guards:
		if g2.type == "STREET":
			g2.state = "IDLE"  # Streife rückt erst nach einem Alarm aus

# Die Einbrecherinnen starten an ihren Startfeldern; Gerät und Tragkraft kommen aus der Ausrüstung.
func _lege_team_an(team: Array, plans: Dictionary, target: Dictionary) -> void:
	var felder := _start_felder(target, team.size())
	for ci in range(team.size()):
		var c: Dictionary = team[ci]
		var st2: Vector2i = felder[ci]
		var gear_ids := _gear_list(c.get("gear", []))
		var gear := _combine_gear(gear_ids)
		crew.append({
			"id": c.id, "name": c.name, "skills": c.skills,
			"gear": gear, "gear_ids": gear_ids,
			# Tragkraft in kg, Werte in data.gd: Stärke (Kampfsport) erhöht sie
			"capacity": GameData.tragkraft_kg(c.skills),
			"pos": center(st2), "facing": Vector2(0, 1), "plan": plans.get(c.id, []), "idx": 0,
			"path": [], "timer": 0.0, "started": false, "done": false,
			"carried": [], "ev": 0.0, "noise": 0.0, "seen_sec": 0.0, "tool_ok": true,
			"act_start": 0.0, "segments": [], "seen_now": false, "used": {}, "im_auto": false, "warte_ms": "",
		})

# Fluchtwagen: steht bereit und ist gerufen, Werte aus der Wagen- und Zielkonfiguration.
func _setze_fluchtwagen(car_cfg: Dictionary, target: Dictionary) -> void:
	car.eta = float(car_cfg.eta)
	car_v = float(car_cfg.get("v", 100.0))
	car_zuladung = float(car_cfg.get("zuladung", 10.0))
	car_auffaelligkeit = float(car_cfg.get("auffaelligkeit", 1.0))
	police_v = 140.0 + float(target.get("guard_rate", 10.0)) * 0.25
	escape_km = float(target.get("escape_km", 10.0))
	car.called = true
	car.present = true
	car.arrive_at = 0.0

# ---------------------------------------------------------------- Schritt
func step(dt: float) -> void:
	if status != "RUNNING":
		return
	time += dt
	if einstieg_time < 0.0 and _jemand_drinnen():
		einstieg_time = time
	if alarm_active:
		_dispatch_patrols()
	if time > TIMEOUT:
		_end("ABBRUCH", Texte.t("end.zeitlimit"))
		return
	for c in crew:
		_step_crew(c, dt)
	_check_loudness(dt)
	_pruefe_verzoegerte_melder()
	_pruefe_vorwarnung()
	_check_patrols(dt)
	_update_car()
	if time - _last_snap >= SNAP - 0.001:
		_snapshot()
	for g in guards:
		_move_guard(g, dt)
	_vision(dt)
	_guard_checks_objects()
	if status != "RUNNING":
		return
	_check_escape()
	if status != "RUNNING":
		return
	if countdown >= 0.0:
		countdown -= dt
		if countdown <= 0.0:
			countdown = 0.0
			_end("GEFASST", Texte.t("end.riegelt_ab"))
			return
	var all_done := true
	var at_exit := true
	for c in crew:
		if not c.done:
			all_done = false
		if not c.im_auto:
			at_exit = false
	# Alle Aktionen fertig: Wenn das Team am Ausgang steht und ein Wagen gerufen ist, wird gewartet.
	if all_done and not (at_exit and car.called):
		_end("ABBRUCH", Texte.t("end.nicht_weg"))

## Schnelle Vorschau: läuft die Simulation ohne Anzeige bis zum Ende.
static func preview(target: Dictionary, team: Array, plans: Dictionary, car_cfg: Dictionary, karte := false) -> Dictionary:
	var s := Sim.create(target, team, plans, car_cfg, karte)
	var guard := 0
	while s.status == "RUNNING" and guard < 20000:
		s.step(DT)
		guard += 1
	return s.result()
