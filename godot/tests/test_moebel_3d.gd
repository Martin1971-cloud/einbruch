extends SceneTree
## Möbel im 3D-Grundriss: Regal, Schreibtisch und Zeitungsständer (Codes R, P, Z) stehen so, wie der Grundriss es verlangt.
## Steht ein Möbel an einer Wand, zeigt seine Raumseite in den Raum (Gegenseite der Wand). Ohne Wand zeigt es nach Süden.
## Aufruf: godot --headless --path . --script res://tests/test_moebel_3d.gd
const MOEBEL := ["R", "P", "Z", "G"]
## Regale und Schränke stehen immer an einer Wand (docs/RAUMREGELN.md, Abschnitt 2)
const WANDMOEBEL := ["R", "G"]

var _fails := 0
var _geprueft := 0


func _check(cond: bool, label: String) -> void:
	if not cond:
		print("  FAIL " + label)
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for id in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[id]
		if not t.has("fine"):
			continue
		var spec := Sim.fine_spec(t)
		for r in spec.paint:
			if not String(r[4]) in MOEBEL:
				continue
			_geprueft += 1
			var bezeichnung := "%s %s bei %s" % [id, r[4], str(r.slice(0, 4))]
			var seiten := ExecWelt.moebel_wand_seiten(t, r)
			var front := ExecWelt.moebel_front(t, r)
			if seiten.is_empty():
				_check(not String(r[4]) in WANDMOEBEL, "%s: Regal oder Schrank steht an einer Wand" % bezeichnung)
				_check(front == Vector2i(0, 1), "%s: ohne Wand zeigt es nach Süden" % bezeichnung)
				continue
			# An mehreren Wänden zählt die Wand an der langen Seite (siehe moebel_front)
			var lang_x: bool = int(r[2]) - int(r[0]) >= int(r[3]) - int(r[1])
			var erwartet: Vector2i = Vector2i(0, 1) if int(r[2]) - int(r[0]) > int(r[3]) - int(r[1]) else -seiten[0]
			for d in seiten:
				if (d.y != 0) == lang_x:
					erwartet = -d
					break
			_check(front == erwartet, "%s: Raumseite liegt der Wand an der langen Seite gegenüber" % bezeichnung)
			_check(not front in seiten, "%s: Raumseite ist nicht die Wandseite" % bezeichnung)
			var mx := int((int(r[0]) + int(r[2])) * 0.5)
			var my := int((int(r[1]) + int(r[3])) * 0.5)
			var raum := Vector2i(mx, my)
			var sb := Sim.SUB
			var nach := Vector2i(int(r[0]) - sb / 2, my) if front.x < 0 else Vector2i(int(r[2]) + sb / 2, my)
			if front.y != 0:
				nach = Vector2i(mx, int(r[1]) - sb / 2) if front.y < 0 else Vector2i(mx, int(r[3]) + sb / 2)
			_check(Sim.plan_tile(t, nach) != "W", "%s: vor dem Möbel ist Raum, keine Wand" % bezeichnung)
			_check(raum != nach, "%s: Raumseite zeigt weg vom Möbel" % bezeichnung)
	for id in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[id]
		for beute in t.get("bild_unter", {}):
			var gefunden := false
			for l in t.loot:
				gefunden = gefunden or l.id == beute
			_check(gefunden, "%s: Bild unter %s, aber die Beute fehlt" % [id, beute])
			_check(GameData.MOEBEL_BILD.has(t.bild_unter[beute]), "%s: Möbeltyp unter %s fehlt" % [id, beute])
			_geprueft += 1
	_pruefe_wandabstand()
	print("Geprüft: %d Möbel" % _geprueft)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Gehweg und Straße sind kein Innenraum: sonst bekäme eine Figur draußen den Umriss für "hinter der Wand".
## Wandmöbel aus der Dekoliste stehen ohne Versatz, damit sie in einer Flucht an der Wand stehen.
func _pruefe_innenraum(welt) -> void:
	var draussen: Array = welt._innenraeume.filter(func(r): return welt._aussen_g[int(r[1] * Sim.SUB) * int(welt._aussen_spec.w) + int(r[0] * Sim.SUB)] == 1)
	_check(draussen.is_empty(), "%d Felder draußen zählen als Innenraum" % draussen.size())
	_check(welt.deko_versatz({"kind": "regal", "rect": [32, 32, 64, 48]}) == Vector2.ZERO, "Wandmöbel haben keinen Versatz")


## Die Regale und Kommoden des Kuriositätenladens haben im gebauten Raum ihren Rücken an der Wandfläche.
func _pruefe_wandabstand() -> void:
	var auto: Dictionary = GameData.CARS["limo"].duplicate(true)
	auto["eta"] = float(auto.eta_base)
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	welt.cfg = {"target": GameData.TARGETS["kuriositaet"], "team": [], "car": auto}
	welt.sim = Sim.create(welt.cfg.target, [], {}, auto)
	root.add_child(welt)
	welt._build_world()
	_pruefe_innenraum(welt)
	var an_der_wand := 0
	for m in welt.find_children("*", "Node3D", true, false):
		# Regale und Kommoden stehen hier alle an einer Wand, die Zeitungsständer im Obergeschoss frei
		if not m.has_meta("moebel") or not m.get_meta("moebel") in ["regal", "kommode"]:
			continue
		var box: AABB = m.transform * welt._modell_box(m)
		var hinten: Vector2i = -ExecGrund.BLICK_RICHTUNG[m.get_meta("blick")]
		if hinten != Vector2i(0, -1):
			continue
		# Die Nordwand steht mittig in ihrem Feld: ihre Fläche liegt bei Feld + 0,75
		var rest := fposmod(box.position.z, 1.0)
		an_der_wand += 1
		_check(absf(rest - (0.75 + ExecGrund.WAND_FUGE)) < 0.03, "%s steht an der Nordwand (Rücken bei %.2f)" % [m.get_meta("moebel"), box.position.z])
	welt._baue_beute(true)
	for zelle in welt._teil_zu:
		if String(welt.cfg.target.map[zelle.y])[zelle.x] != "S":
			continue
		var tuer: Node3D = welt._teil_zu[zelle]
		var tresor := tuer.get_parent() as Node3D
		var innen: AABB = tresor.transform * welt._modell_box(tresor)
		for id in welt.cfg.target.loot.filter(func(l): return Sim._v2i(l.pos) == zelle).map(func(l): return l.id):
			var bild: Vector3 = welt._loot_nodes[id].position
			_check(innen.grow(-0.05).has_point(bild), "Beute %s liegt im Tresor, nicht davor" % id)
	_check(an_der_wand >= 3, "Wandmöbel an der Nordwand gefunden (%d)" % an_der_wand)
	welt.free()
