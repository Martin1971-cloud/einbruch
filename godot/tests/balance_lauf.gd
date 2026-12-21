extends SceneTree
## Balancing-Testdurchlauf (ohne Grafik): je Gebäude, Fahrzeug und Teamgröße Ergebnis, Auszahlung und Kosten.
## Aufruf: godot --headless --path . --script res://tests/balance_lauf.gd

## Grundausrüstung für jedes Teammitglied (einmalige Anschaffung, wirkt auch in der Simulation).
const GEAR_BASIS := "gloves"
const AUTOS := ["limo", "kleinwagen", "kleinlaster", "kombi", "sport"]


func _crew(id: String) -> Dictionary:
	for c in GameData.CREW:
		if c.id == id:
			var d: Dictionary = c.duplicate(true)
			d["gear"] = [GEAR_BASIS]
			return d
	return {}


## Einmalige Kosten der Werkzeuge: jedes Werkzeug, das in irgendeinem Plan vorkommt, wird einmal gekauft.
func _werkzeug_kosten(plans: Dictionary) -> int:
	var nutzt := {}
	for pid in plans:
		for a in plans[pid]:
			if a.t == "TOOL":
				nutzt[str(a.tool)] = true
	var summe := 0
	for w in nutzt:
		summe += int(GameData.TOOLS[w].price)
	return summe


## Einmalige Kosten der Kleidung: je Teammitglied (inkl. Otto).
func _kleidung_kosten(anzahl: int) -> int:
	return anzahl * int(GameData.GEAR[GEAR_BASIS].price)


## Ein Lauf mit festem Plan: Teodor führt den Einbruch aus, die anderen gehen zum Wagen.
func _run(target_id: String, team_ids: Array, plan: Array, car: String) -> Dictionary:
	var team := []
	var plans := {}
	for id in team_ids:
		team.append(_crew(id))
	for id in team_ids:
		plans[id] = [{"t": "MOVE", "to": "fluchtwagen", "board": true}]
	plans["teo"] = plan.duplicate(true)
	if not team_ids.has("otto"):
		team.append(_crew("otto"))
	plans["otto"] = [{"t": "MOVE", "to": "fluchtwagen", "board": true}]
	return _lauf(target_id, team, plans, car)


## Bester Erlös an einem Hehler: der Spieler geht mit der ganzen Beute zu einem Hehler.
func _erloes(beute: Array) -> int:
	var best := 0
	for id in GameData.HEHLER_ORDER:
		best = maxi(best, GameData.auszahlung(beute, id))
	return best


func _lauf(target_id: String, team: Array, plans: Dictionary, car: String) -> Dictionary:
	var s := Sim.create(GameData.TARGETS[target_id], team, plans, GameData.car_now(car, 85.0))
	var n := 0
	while s.status == "RUNNING" and n < 20000:
		s.step(Sim.DT)
		n += 1
	var fees := 0
	for c in team:
		fees += int(c.fee)
	# Erlös: die Beute aus der Tasche, verkauft an einem Hehler (bester Satz für die ganze Beute)
	var beute: Array = []
	for b in s.beute_mitgenommen:
		beute.append([int(b.value), str(b.kat)])
	return {"status": s.status, "payout": _erloes(beute), "fees": fees, "time": s.time, "alarm": s.alarm_active,
		"crew": team.size(), "werkzeug": _werkzeug_kosten(plans), "car": car, "heat": s.fence_heat()}


## Verteilt den Plan auf das Team: der Eingang bleibt bei Teodor, jeder Werkzeug-Block (Gehen + Werkzeug + Öffnen + Beute)
## geht reihum an die Teammitglieder, die das Werkzeug können. Alle warten vor der Tür, bis der Eingang offen ist.
func _verteilt(plan: Array, ids: Array) -> Dictionary:
	var blocks: Array = []
	var cur: Array = []
	var pending_move: Dictionary = {}
	var ende: Array = []
	for a in plan:
		if a.t == "CALL_CAR" or (a.t == "MOVE" and a.get("to", "") == "fluchtwagen"):
			ende.append(a)
			continue
		if a.t == "MOVE" and a.has("cell"):
			if not cur.is_empty():
				blocks.append(cur)
				cur = []
			pending_move = a
			continue
		if a.t == "TOOL":
			if not cur.is_empty():
				blocks.append(cur)
			cur = []
		if cur.is_empty() and not pending_move.is_empty():
			cur.append(pending_move)
			pending_move = {}
		cur.append(a)
	if not cur.is_empty():
		blocks.append(cur)
	var out := {}
	for id in ids:
		out[id] = []
	# Zeitabschätzung je Person: wer am frühesten frei ist, bekommt den nächsten Block (Helfer warten zuerst 18 s).
	var frei := {}
	for id in ids:
		frei[id] = 0.0 if id == "teo" else 18.0
	var letzter := "teo"
	var oben := false
	for i in range(blocks.size()):
		var who: String = "teo"
		if i > 0:
			if oben or not _hat_werkzeug(blocks[i]):
				who = letzter
			else:
				var kandidaten := _kann(blocks[i], ids)
				who = kandidaten[0]
				for k in kandidaten:
					if float(frei[k]) < float(frei[who]):
						who = k
		out[who].append_array(blocks[i])
		frei[who] = float(frei[who]) + _dauer(blocks[i])
		letzter = who
		if _hat_treppe(blocks[i]):
			oben = not oben
	for id in ids:
		if id != "teo":
			out[id] = [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "WAIT", "sec": 18.0}] + out[id]
			out[id].append({"t": "MOVE", "to": "fluchtwagen", "board": true})
	out["teo"].append_array(ende)
	return out


## Grobe Zeitabschätzung eines Blocks in Sekunden (Gehen, Werkzeug, Öffnen, Beute, Treppe).
func _dauer(block: Array) -> float:
	var sec := 0.0
	for a in block:
		match a.t:
			"MOVE":
				sec += 0.0 if a.get("to", "") == "fluchtwagen" else 8.0
			"TOOL":
				sec += float(GameData.TOOLS[a.tool].time)
			"TREPPE":
				sec += 3.0
			"WAIT":
				sec += float(a.get("sec", 0.0))
			_:
				sec += 2.0
	return sec


func _hat_treppe(block: Array) -> bool:
	for a in block:
		if a.t == "TREPPE":
			return true
	return false


func _hat_werkzeug(block: Array) -> bool:
	for a in block:
		if a.t == "TOOL":
			return true
	return false


## Wer kann einen Block ausführen? Alle Teammitglieder, deren Fähigkeit für das Werkzeug mindestens den Mindestwert hat.
func _kann(block: Array, ids: Array) -> Array:
	var werkzeug := ""
	for a in block:
		if a.t == "TOOL":
			werkzeug = str(a.tool)
	if werkzeug == "":
		return ids
	var t: Dictionary = GameData.TOOLS[werkzeug]
	var ok: Array = []
	for id in ids:
		var c := _crew(id)
		if float(c.skills.get(t.type, 0)) >= float(t.get("min", 0)):
			ok.append(id)
	return ok if not ok.is_empty() else ["teo"]


## Aufgaben je Person (ohne Gehen und Warten), zur Diagnose der Verteilung.
func _aufgaben(plans: Dictionary) -> String:
	var teile := []
	for id in plans:
		var n := 0
		for a in plans[id]:
			if a.t != "MOVE" and a.t != "WAIT":
				n += 1
		teile.append("%s %d" % [id, n])
	return ", ".join(teile)


func _plans() -> Dictionary:
	var entry := [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"}, {"t": "OPEN", "on": "eingangstuer"}]
	return {
		"kiosk": [
			{"t": "MOVE", "to": "aussen_eingang"}, {"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"}, {"t": "OPEN", "on": "eingangstuer"},
			{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]}, {"t": "TOOL", "tool": "lockpick", "on": "kasse"}, {"t": "OPEN", "on": "kasse"}, {"t": "TAKE", "loot": "kasse"},
			{"t": "MOVE", "cell": [8, 2]}, {"t": "TOOL", "tool": "lockpick", "on": "safe"}, {"t": "OPEN", "on": "safe"}, {"t": "TAKE", "loot": "safe"},
			{"t": "CALL_CAR"}, {"t": "MOVE", "to": "fluchtwagen", "board": true},
		],
	}


## Die Teile eines Gebäude-Plans: Eingang, Hineingehen, Tür schließen, Innentüren (je Tür ein Block),
## Beute (je Beute ein Block), Ausgang. Jeder Block beginnt mit dem Weg zu seinem Standplatz.
## Jeder Schritt wird mit einer Simulation geplant, die den Zustand der Türen mitführt.
func _gebaeude_teile(tid: String) -> Dictionary:
	var t: Dictionary = GameData.TARGETS[tid]
	var eingang := Sim._v2i(t.points.eingangstuer)
	var sim := Sim.create(t, _teamliste(["teo", "otto"]), {}, GameData.car_now("limo", 85.0))
	sim.open_cells[eingang] = true
	var innen := _innenfeld(eingang, Sim._v2i(t.points.aussen_eingang))
	var weit: Vector2i = innen + (innen - eingang)
	var tueren: Array = []
	var tuer_liste: Array = []
	for d in t.doors:
		if not sim.ist_aussentuer(Sim._v2i(d.pos)):
			tuer_liste.append(d)
	tuer_liste.sort_custom(func(a, b): return Sim._v2i(a.pos).distance_to(eingang) < Sim._v2i(b.pos).distance_to(eingang))
	# Eine Tür kann erst offen sein, wenn die Tür davor offen ist: so lange wiederholen, bis nichts mehr geht.
	var fortschritt := true
	while fortschritt:
		fortschritt = false
		for d in tuer_liste.duplicate():
			var tpos := Sim._v2i(d.pos)
			var stand := _anlauf(t, sim, eingang, tpos)
			if stand.is_empty():
				continue
			var block: Array = _hin(stand)
			block.append({"t": "TOOL", "tool": "lockpick", "on": d.id})
			block.append({"t": "OPEN", "on": d.id})
			tueren.append(block)
			sim.open_cells[tpos] = true
			tuer_liste.erase(d)
			fortschritt = true
	var beute: Array = []
	var beute_liste: Array = []
	for l in t.loot:
		if not l.get("leer", false):
			beute_liste.append(l)
	beute_liste.sort_custom(func(a, b): return Sim._v2i(a.pos).distance_to(eingang) < Sim._v2i(b.pos).distance_to(eingang))
	for l in beute_liste:
		var stand := _anlauf(t, sim, eingang, Sim._v2i(l.pos))
		if stand.is_empty():
			push_warning("kein Anlauf für %s" % l.id)
			continue
		var block: Array = _hin(stand)
		block.append({"t": "TOOL", "tool": "lockpick", "on": l.id})
		block.append({"t": "OPEN", "on": l.id})
		block.append({"t": "TAKE", "loot": l.id})
		beute.append({"gewicht": float(l.weight), "aktionen": block})
	return {
		"eingang": [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"}, {"t": "OPEN", "on": "eingangstuer"}],
		"rein": [{"t": "MOVE", "cell": [weit.x, weit.y]}, {"t": "MOVE", "cell": [innen.x, innen.y]}],
		"zu": [{"t": "CLOSE", "on": "eingangstuer"}],
		"tueren": tueren,
		"beute": beute,
		"raus": [{"t": "MOVE", "cell": [weit.x, weit.y]}, {"t": "MOVE", "cell": [innen.x, innen.y]}, {"t": "OPEN", "on": "eingangstuer"}],
	}


## Zwei Schritte zum Stehen vor dem Objekt, damit die Person in Blickrichtung steht.
func _hin(stand: Array) -> Array:
	return [{"t": "MOVE", "cell": [stand[0].x, stand[0].y]}, {"t": "MOVE", "cell": [stand[1].x, stand[1].y]}]


## Etage einer Feldzeile nach den Etagen des Gebäudes ("eg" ohne Etagen).
func _etage(t: Dictionary, zelle: Vector2i) -> String:
	for e in t.get("floors", []):
		var rows: Array = e.rows
		if zelle.y >= int(rows[0]) and (rows.size() < 2 or zelle.y < int(rows[1])):
			return str(e.id)
	return "eg"


## Der Treppenpunkt, der auf der gegebenen Etage liegt.
func _treppe_punkt(t: Dictionary, etage: String) -> String:
	for key in t.points:
		if str(key).begins_with("treppe_") and _etage(t, Sim._v2i(t.points[key])) == etage:
			return str(key)
	return ""


## Fügt vor jeden Block einen Etagenwechsel ein, wenn sein Standplatz auf einer anderen Etage liegt.
## Gibt die Aktionen und die Etage zurück, auf der die Person danach steht.
func _mit_etage(t: Dictionary, bloecke: Array, etage: String) -> Dictionary:
	var out: Array = []
	for b in bloecke:
		var ziel := _etage(t, Vector2i(int(b[0].cell[0]), int(b[0].cell[1])))
		if ziel != etage:
			out.append({"t": "MOVE", "to": _treppe_punkt(t, etage)})
			out.append({"t": "TREPPE"})
			etage = ziel
		out.append_array(b)
	return {"aktionen": out, "etage": etage}


## Zurück ins Erdgeschoss, wenn die Person oben steht (für den Ausgang).
func _zurueck(t: Dictionary, etage: String) -> Array:
	if etage == "eg":
		return []
	return [{"t": "MOVE", "to": _treppe_punkt(t, etage)}, {"t": "TREPPE"}]


## Eine Person macht alles: Eingang, Türen, Beute, Ausgang.
func _gebaeude_plan(tid: String) -> Array:
	var t: Dictionary = GameData.TARGETS[tid]
	var teile := _gebaeude_teile(tid)
	var beute_bloecke: Array = []
	for b in teile.beute:
		beute_bloecke.append(b.aktionen)
	var tueren := _mit_etage(t, teile.tueren, "eg")
	var beute := _mit_etage(t, beute_bloecke, tueren.etage)
	var plan: Array = teile.eingang + teile.rein + teile.zu + tueren.aktionen + beute.aktionen
	plan.append_array(_zurueck(t, beute.etage))
	plan.append_array(teile.raus)
	plan.append({"t": "CALL_CAR"})
	plan.append({"t": "MOVE", "to": "fluchtwagen", "board": true})
	return plan


## Zwei Personen: Teodor macht Eingang, Türen und Ausgang, die Beute wird nach Tragkraft verteilt (schwerste zuerst).
## Otto kommt nach dem Öffnen der Tür dazu und wartet, bis die Innentüren offen sind. Signale halten die Reihenfolge.
func _zwei_plaene(tid: String) -> Dictionary:
	var t: Dictionary = GameData.TARGETS[tid]
	var teile := _gebaeude_teile(tid)
	var rest := {"teo": GameData.tragkraft_kg(_crew("teo").skills), "otto": GameData.tragkraft_kg(_crew("otto").skills)}
	var zuteilung := {"teo": [], "otto": []}
	var beute: Array = teile.beute.duplicate()
	beute.sort_custom(func(a, b): return a.gewicht > b.gewicht)
	for b in beute:
		var wer := "teo" if rest.teo >= rest.otto else "otto"
		zuteilung[wer].append(b.aktionen)
		rest[wer] -= b.gewicht
	var teo_tueren := _mit_etage(t, teile.tueren, "eg")
	var teo_beute := _mit_etage(t, zuteilung.teo, teo_tueren.etage)
	var plan_teo: Array = teile.eingang + [{"t": "FLAG_SET", "flag": "tuer"}] + teile.rein + [{"t": "FLAG_WAIT", "flag": "drinnen"}] + teile.zu
	plan_teo += teo_tueren.aktionen + [{"t": "FLAG_SET", "flag": "innen_offen"}] + teo_beute.aktionen
	plan_teo.append({"t": "FLAG_WAIT", "flag": "otto_fertig"})
	plan_teo.append_array(_zurueck(t, teo_beute.etage))
	plan_teo.append_array(teile.raus)
	plan_teo.append({"t": "FLAG_SET", "flag": "ausgang"})
	plan_teo.append({"t": "CALL_CAR"})
	plan_teo.append({"t": "MOVE", "to": "fluchtwagen", "board": true})
	var otto_beute := _mit_etage(t, zuteilung.otto, "eg")
	var plan_otto: Array = [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "FLAG_WAIT", "flag": "tuer"}]
	plan_otto.append_array(teile.rein)
	plan_otto.append({"t": "FLAG_SET", "flag": "drinnen"})
	plan_otto.append({"t": "FLAG_WAIT", "flag": "innen_offen"})
	plan_otto += otto_beute.aktionen
	plan_otto.append({"t": "FLAG_SET", "flag": "otto_fertig"})
	plan_otto.append_array(_zurueck(t, otto_beute.etage))
	plan_otto.append({"t": "FLAG_WAIT", "flag": "ausgang"})
	plan_otto.append({"t": "MOVE", "to": "fluchtwagen", "board": true})
	return {"teo": plan_teo, "otto": plan_otto}


## Das Feld hinter der Eingangstür, von draußen aus gesehen (die Tür liegt zwischen außen und innen).
func _innenfeld(eingang: Vector2i, aussen: Vector2i) -> Vector2i:
	return eingang + (eingang - aussen)


## Erreichbar: das Startfeld selbst zählt, sonst findet die Wegsuche für Länge null keinen Weg.
func _erreicht(sim: Sim, start: Vector2, zelle: Vector2i) -> bool:
	return Sim.center(zelle) == start or not sim.path_to(start, zelle).is_empty()


## Zwei Felder (weit, nah) in Blickrichtung auf das Objekt, die die Simulation erreicht. Leer, wenn keiner passt.
func _anlauf(t: Dictionary, sim: Sim, eingang: Vector2i, pos: Vector2i) -> Array:
	# Ein Ziel auf einer anderen Etage erreicht man über die Treppe dieser Etage, nicht über den Weg im EG.
	var ursprung := Sim.center(eingang)
	var etage := _etage(t, pos)
	if etage != "eg":
		ursprung = Sim.center(Sim._v2i(t.points[_treppe_punkt(t, etage)]))
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nah: Vector2i = pos + d
		var weit: Vector2i = pos + d * 2
		if _erreicht(sim, ursprung, nah) and _erreicht(sim, ursprung, weit):
			return [weit, nah]
	return []


func _zeile(r: Dictionary) -> String:
	var car_rent := int(GameData.CARS[r.car].rent)
	var car_kauf := 0 if car_rent > 0 else int(GameData.CARS[r.car].price)
	var net: int = int(r.payout) - int(r.fees) - car_rent
	var ausr: int = int(r.werkzeug) + _kleidung_kosten(int(r.crew)) + car_kauf
	var kontostand: int = Game.START_MONEY - ausr + net
	return "  %-10s %d Pers.: %-16s Erlös %6d  Laufkosten %6d  Ergebnis %+8d  Erstausstattung %6d  Kontostand %+8d  Zeit %4.0f s  Alarm %-5s Hitze %5.1f" % [
		r.car, int(r.crew), str(r.status), int(r.payout), int(r.fees) + car_rent, net, ausr, kontostand, float(r.time), str(r.alarm), float(r.heat)]


## Ein Team mit mehr Personen als Sitze im Fluchtwagen lässt sich nicht ausführen (wie im Planer).
func _passt(car: String, personen: int) -> bool:
	return personen <= int(GameData.CARS[car].sitze)


## Zeile für eine gesperrte Kombination: keine Simulation, nur der Grund
func _gesperrt(car: String, personen: int) -> String:
	return "  %-10s %d Pers.: gesperrt, nur %d Sitze" % [car, personen, int(GameData.CARS[car].sitze)]


func _init() -> void:
	var plaene := {"kiosk": _plans()["kiosk"], "kuriositaet": _gebaeude_plan("kuriositaet")}
	var teams := [["teo"], ["teo", "ilja"], ["teo", "ilja", "rosa"]]
	print("Startgeld: %d €, Grundausrüstung je Person: %s" % [Game.START_MONEY, GEAR_BASIS])
	for tid in plaene:
		print("== %s ==" % tid)
		for car in AUTOS:
			for t in teams:
				var personen: int = t.size() + 1  # Otto kommt in _run immer dazu
				if _passt(car, personen):
					print(_zeile(_run(tid, t, plaene[tid], car)))
				else:
					print(_gesperrt(car, personen))
	print("== kiosk verteilt (Otto gehört zum Team der Aufgaben) ==")
	for t in [["teo", "otto"], ["teo", "ilja", "otto"], ["teo", "ilja", "rosa", "otto"]]:
		if not _passt("limo", t.size()):
			print(_gesperrt("limo", t.size()))
			continue
		var verteilt := _verteilt(plaene["kiosk"], t)
		print(_zeile(_lauf("kiosk", _teamliste(t), verteilt, "limo")))
		print("      Aufgaben je Person: %s" % _aufgaben(verteilt))
	print("== kuriositaet, Teodor und Otto mit getrennten Teilen ==")
	for car in AUTOS:
		if _passt(car, 2):
			print(_zeile(_lauf("kuriositaet", _teamliste(["teo", "otto"]), _zwei_plaene("kuriositaet"), car)))
		else:
			print(_gesperrt(car, 2))
	quit(0)


func _teamliste(ids: Array) -> Array:
	var team := []
	for id in ids:
		team.append(_crew(id))
	return team
