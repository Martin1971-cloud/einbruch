class_name ExecAnzeige
extends ExecWelt
## Ausführung, Anzeige: Figuren bewegen und animieren, Etagen, Sicht- und Wachkegel, Stand der Anzeige.

## Aktionen, bei denen die Person an einem Objekt arbeitet und dafür ein Arbeitsbild zeigt.
const ARBEITS_AKTIONEN := ["TOOL", "OPEN", "CLOSE"]

## Schrittlänge eines Menschen in Metern (1 Feld = 1 m). Die Gehstellung folgt der zurückgelegten Strecke,
## damit das Beintempo zur Geschwindigkeit der Figur passt (auch bei 4x oder 16x).
const SCHRITT_M := 0.7

## Auf und ab je Schritt. Nur bei Figuren mit wenigen Gehbildern; feinere Bilder enthalten die Bewegung schon.
func _wippen(key: String, dir: Vector2, doppelschritte: float) -> float:
	if FigurRichtung.gehbilder(key, dir) > FigurRichtung.GEHBILDER_EINFACH:
		return 0.0
	return 0.05 * absf(sin(doppelschritte * FigurRichtung.GEHBILDER_EINFACH * PI))

## Schrittanimation: wechselt die Gehstellung, solange sich die Figur bewegt.
## Wachen wechseln im Stehen zwischen Normalhaltung und Gürtel-Haltung (wechselt = true).
func _animate_figure(node: Node3D, moving: bool, act := "", wechselt := false) -> void:
	## Ansicht nach Blickrichtung. Gibt es acht Richtungen für die Figur, gilt die. Sonst:
	## links/rechts Seite, nach oben Rücken, nach unten Vorderseite. Im Stehen bleibt die zuletzt eingenommene Blickrichtung.
	var spr: Sprite3D = node.get_node("Sprite")
	var key: String = node.get_meta("key")
	var dir: Vector2 = node.get_meta("dir", Vector2(0, 1))
	var t := Time.get_ticks_msec() / 1000.0
	var pose := "idle"
	if not moving and act in ARBEITS_AKTIONEN:
		pose = "arbeit"
		spr.position.y = FIG_H * 0.5
	elif not moving and wechselt:
		pose = FigurRichtung.wartepose(t)
		spr.position.y = FIG_H * 0.5 + 0.012 * sin(t * 2.0 + float(node.get_instance_id() % 7))
	elif moving:
		var doppelschritte: float = float(node.get_meta("weg", 0.0)) / (SCHRITT_M * 2.0)
		pose = FigurRichtung.geh_pose(key, dir, doppelschritte)
		spr.position.y = FIG_H * 0.5 + _wippen(key, dir, doppelschritte)
	else:
		spr.position.y = FIG_H * 0.5 + 0.012 * sin(t * 2.0 + float(node.get_instance_id() % 7))
	var acht := FigurRichtung.bild_pfad(key, FigurRichtung.pose_name(pose), dir)
	if acht != "":
		spr.texture = load(acht)
		spr.flip_h = false
		return
	# Arbeitsbild nur für die Seitenansicht, sonst wie im Stehen
	if pose == "arbeit":
		if absf(dir.x) >= absf(dir.y) and ResourceLoader.exists("res://assets/sprites/%s_side_arbeit.png" % key):
			spr.texture = _tex_for(key + "_side", "arbeit")
			spr.flip_h = dir.x < 0.0
			return
		pose = "idle"
	if absf(dir.x) >= absf(dir.y):
		spr.texture = _tex_for(key + "_side", pose)
		spr.flip_h = dir.x < 0.0
	elif dir.y < 0.0:
		spr.texture = _tex_for(key + "_back", pose)
		spr.flip_h = false
	else:
		spr.texture = _tex_for(key, pose)
		spr.flip_h = false

func _figure_moved(node: Node3D) -> bool:
	var last: Vector3 = node.get_meta("last")
	var delta := node.position - last
	var moved := delta.length() > 0.001
	if moved:
		node.set_meta("dir", Vector2(delta.x, delta.z).normalized())
		node.set_meta("weg", float(node.get_meta("weg", 0.0)) + delta.length())
	node.set_meta("last", node.position)
	return moved

## Laufende Aktion einer Person (TOOL, OPEN, TAKE) oder "".
func _current_act(c: Dictionary) -> String:
	if c.get("started", false) and c.idx < c.plan.size():
		return str(c.plan[c.idx].t)
	return ""

## Zeigt, was die Person gerade tut: Werkzeug (Zittern am Schloss), Öffnen (Oberkörper), Aufnehmen (Bücken).
func _animate_action(node: Node3D, act: String) -> void:
	var spr: Sprite3D = node.get_node("Sprite")
	var t := Time.get_ticks_msec() / 1000.0
	match act:
		"TOOL":
			spr.rotation.z = sin(t * 18.0) * 0.08
			spr.scale = Vector3.ONE
		"OPEN", "CLOSE":
			spr.rotation.z = sin(t * 4.0) * 0.04
			spr.scale = Vector3.ONE
		"TAKE":
			spr.rotation.z = 0.0
			spr.scale = Vector3(1.0, 0.9 + 0.1 * absf(cos(t * 3.0)), 1.0)
		_:
			spr.rotation.z = 0.0
			spr.scale = Vector3.ONE

func _sync() -> void:
	_sync_body()
	_sync_vordere_wand()
	_sync_roentgen()
	_apply_floor_view()

## Röntgen-Kreis: Mitte ist die erste Figur des Teams. Die Wände ziehen ihren Abstand zu dieser Stelle selbst ab.
func _sync_roentgen() -> void:
	if _roentgen_mats.is_empty() or sim.crew.is_empty():
		return
	var figur: Node3D = _crew_nodes[sim.crew[0].id]
	for m in _roentgen_mats:
		(m as ShaderMaterial).set_shader_parameter("spieler_pos", figur.position)

func _floor_index_by_id(id: String) -> int:
	var fl: Array = cfg.target.get("floors", [])
	for i in range(fl.size()):
		if str(fl[i].id) == id:
			return i
	return -1

func _on_floor_pick(id: String) -> void:
	_floor_pick = id
	_etagen_ansicht(id == "alle")
	if id == "alle":
		_cam.transform = _cam_home
	else:
		_move_cam_to_floor(_follow_floor if id == "folgen" else _floor_index_by_id(id))
	_sync()  # sofort, damit die Wahl auch bei angehaltenem Ablauf wirkt und Ausgeblendetes wiederkommt

func _move_cam_to_floor(idx: int) -> void:
	var fl: Dictionary = cfg.target.floors[idx]
	var zc := (float(fl.rows[0]) + float(fl.rows[1])) * 0.5 - (float(fl.rows[0]) - float(cfg.target.floors[0].rows[0]))
	var y := float(idx) * LEVEL_H
	_cam.transform = _cam_pose(Vector3(_cam_mid.x, y, zc), _cam_dist)

func _followed_floor() -> int:
	# Gewählte Person hat Vorrang, sonst die erste, die gerade läuft
	for c in sim.crew:
		if c.id == _gewaehlt or (_gewaehlt == "" and not c.path.is_empty() and not c.done):
			var y := float(c.pos.y) / float(Sim.SUB)
			return _floor_idx_z(y + 0.5)
	return _follow_floor

## Klick auf eine Person wählt sie: die Etagenansicht folgt dann ihr. Nur der nächste Treffer im Umkreis zählt.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if sim == null or _cam == null:
		return
	var best := ""
	var best_d := 40.0
	for c in sim.crew:
		var node: Node3D = _crew_nodes.get(c.id)
		if node == null or _cam.is_position_behind(node.global_position):
			continue
		var d: float = _cam.unproject_position(node.global_position + Vector3.UP * 0.8).distance_to(event.position)
		if d < best_d:
			best_d = d
			best = c.id
	if best == "":
		return
	_gewaehlt = best
	_apply_floor_view()
	get_viewport().set_input_as_handled()

## Bild hoch und Bild runter wechseln die Etage (von der gerade gezeigten aus)
func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if sim == null or cfg.target.get("floors", []).is_empty():
		return
	var schritt := 0
	if event.keycode == KEY_PAGEUP:
		schritt = -1
	elif event.keycode == KEY_PAGEDOWN:
		schritt = 1
	else:
		return
	var fl: Array = cfg.target.floors
	var idx := _floor_index_by_id(_floor_pick)
	if idx < 0:
		idx = _followed_floor()
	_on_floor_pick(str(fl[clampi(idx + schritt, 0, fl.size() - 1)].id))
	get_viewport().set_input_as_handled()

func _floor_of_y(y: float) -> int:
	var n: int = cfg.target.get("floors", []).size()
	return clampi(int(floor(y / LEVEL_H)), 0, maxi(n - 1, 0))

func _sitzt_im_wagen(figur: Node) -> bool:
	var id: Variant = _crew_nodes.find_key(figur)
	return sim.crew.any(func(c): return c.id == id and c.get("im_auto", false))

func _apply_floor_view() -> void:
	if cfg.target.get("floors", []).is_empty():
		return
	var show := -1
	if _floor_pick == "folgen":
		var f := _followed_floor()
		if f != _follow_floor:
			_follow_floor = f
			_move_cam_to_floor(f)
		show = f
	elif _floor_pick != "alle":
		show = _floor_index_by_id(_floor_pick)
	for n in _static_floor:
		var fi: int = _static_floor[n]
		(n as Node3D).visible = fi < 0 or show < 0 or fi == show
	var figuren := _crew_nodes.values()
	for n in get_children():
		if not (n is Node3D) or n is Light3D or n is Camera3D or n == _car_node or _static_floor.has(n):
			continue
		var hidden := false
		if show >= 0:
			var p: Vector3 = (n as Node3D).position
			if p.x >= _bx0 and p.x <= _bx1 and _floor_of_y(p.y) != show:
				hidden = true
		if figuren.has(n):
			(n as Node3D).visible = not hidden and not _sitzt_im_wagen(n)
		elif hidden:
			(n as Node3D).visible = false

## Ort einer Person in der 3D-Ansicht. Auf der Treppe geht sie auf dem Grundriss vom unteren zum oberen
## Treppenende und steigt dabei von Etage zu Etage. Die Simulation zählt die Felder zwischen den Etagen
## nicht als Weg, deshalb wird der Weg hier aus den beiden Enden berechnet.
## Vor jedem Simulationsschritt: wo alle gerade stehen.
func _merke_orte() -> void:
	for wer in sim.crew + sim.guards:
		_vorher[wer.id] = wer.pos

## Die Simulation rechnet nur zehnmal je Sekunde. Angezeigt wird der Ort zwischen den letzten beiden Schritten,
## sonst springt die Figur und zeigt in den Bildern dazwischen das Standbild.
func _zwischen_ort(wer: Dictionary) -> Vector2:
	var alt: Vector2 = _vorher.get(wer.id, wer.pos)
	if finished or Sim.cu(alt).distance_to(Sim.cu(wer.pos)) > 1.0:
		return wer.pos  # versetzt (Treppe, Einsteigen): nicht quer durch den Raum gleiten
	return alt.lerp(wer.pos, clampf(_acc / Sim.DT, 0.0, 1.0))

func _figur_position(c: Dictionary) -> Vector3:
	if _current_act(c) == "TREPPE" and c.has("treppe_ziel"):
		var fortschritt := clampf(1.0 - c.timer / Sim.STAIRS_TIME, 0.0, 1.0)
		var von := _L(_sim_punkt(c.treppe_von))
		var nach := _L(_sim_punkt(Sim.center(c.treppe_ziel)))
		return von.lerp(nach, fortschritt)
	return _L(_sim_punkt(_zwischen_ort(c)))

func _sim_punkt(v: Vector2) -> Vector3:
	var f := Sim.cu(v)
	return Vector3(f.x + 0.5, 0, f.y + 0.5)

func _sync_body() -> void:
	_sync_crew()
	_sync_guards()
	_sync_tueren()
	_sync_panel_led()
	_sync_wandbilder()
	_sync_alarm_licht()
	_sync_vitrinen()
	_sync_beute()
	_sync_schaufenster()
	_sync_behaelter()
	_sync_bearbeitung()
	_car_node.visible = sim.car.present
	_refresh_ui()

func _sync_crew() -> void:
	for c in sim.crew:
		var node: Node3D = _crew_nodes[c.id]
		node.position = _figur_position(c)
		# Eingestiegen: die Person ist im Auto und verschwindet aus dem Bild
		node.visible = not c.get("im_auto", false)
		var moved := _figure_moved(node)
		# Steht die Person still und arbeitet an einem Objekt, schaut sie zu diesem Objekt (Sim setzt facing bei Reichweite)
		var fac: Vector2 = c.get("facing", Vector2.ZERO)
		if not moved and fac.length() > 0.001:
			node.set_meta("dir", fac.normalized())
		_animate_figure(node, moved, _current_act(c))
		_animate_action(node, _current_act(c))
		var kopf := String(c.name).split(" ")[0]
		node.get_node("Name").text = kopf
		# Warten: Name und Hinweis in einer Zeile ("Ilja: ⏳ wartet"), damit sich Schilder nebeneinander nicht überlagern
		if str(c.get("warte_ms", "")) != "":
			node.get_node("Name").text = Texte.t("sim.wartet_schild") % kopf
		# Die Schrift hat die Farbe der Person, damit die Hinweise zu ihr gehören
		# Die gewählte Person hebt sich mit gelber Schrift ab
		node.get_node("Name").modulate = Color(1.0, 0.9, 0.3) if c.id == _gewaehlt else GridView.COLORS.get(c.id, Color.WHITE)
		# Namensschild: liegen zwei Personen auf demselben Feld, steht das eine höher
		var rank := 0
		for other in sim.crew:
			if other.id == c.id:
				break
			if Sim.cu(other.pos).distance_to(Sim.cu(c.pos)) < 1.2:
				rank += 1
		node.get_node("Name").position.y = NAME_HOCH + 0.62 * rank

func _sync_guards() -> void:
	for g in sim.guards:
		var node2: Node3D = _guard_nodes[g.id]
		node2.position = _L(_sim_punkt(_zwischen_ort(g)))
		node2.visible = g.state != "IDLE" and g.state != "OUT"
		_animate_figure(node2, _figure_moved(node2), "", true)
		var s: float = g.suspicion
		node2.scale = Vector3.ONE * (1.0 + s / 400.0)

# Türen schwingen weich auf und zu (Ziel: 90° offen oder zu)
func _sync_tueren() -> void:
	for cell in _door_nodes:
		var hinge: Node3D = _door_nodes[cell]
		var target_a := -PI * 0.5 * 0.92 if sim.open_cells.has(cell) else 0.0
		hinge.rotation.y = move_toward(hinge.rotation.y, target_a, 0.08)

# Alarmpanel: die Lampe blinkt, solange der Alarm läuft und die Anlage nicht überbrückt ist
func _sync_panel_led() -> void:
	if _panel_led == null:
		return
	var blink := int(Time.get_ticks_msec() / 250) % 2 == 0
	var on: bool = sim.alarm_active and not bool(sim.panel.get("bypassed", false)) and blink
	if on != _panel_on:
		_panel_on = on
		_panel_led.material_override = _mat(Color(1.0, 0.2, 0.15) if on else Color(0.2, 0.9, 0.3), 0.3, 0.0, 2.5 if on else 0.2)

# Wandbilder: nur solange das Bild noch hängt
func _sync_wandbilder() -> void:
	for pid in _paint_nodes:
		(_paint_nodes[pid] as MeshInstance3D).visible = sim.loot[pid].state == "ROOM"

# Steuerkasten-Klappe, Scheinwerfer und Sirene: leuchten bzw. blinken bei Alarm
func _sync_alarm_licht() -> void:
	if _panel_flap != null:
		_panel_flap.rotation.x = move_toward(_panel_flap.rotation.x, -PI * 0.5 if bool(sim.panel.get("bypassed", false)) else 0.0, 0.05)
	var alarm: bool = sim.alarm_active
	var flash := int(Time.get_ticks_msec() / 300) % 2 == 0
	for sp in _spots:
		(sp as SpotLight3D).light_energy = move_toward((sp as SpotLight3D).light_energy, 3.0 if alarm else 0.0, 0.2)
	if _siren != null:
		_siren.visible = alarm and flash
		_siren.rotation.y += 0.2

# Vitrinen-Deckel: verschwinden, sobald die Vitrine offen ist (der Korpus zeigt dann den offenen Innenraum)
func _sync_vitrinen() -> void:
	for cell in _case_lids:
		var case_open := false
		for lid_id in sim.loot:
			var ll: Dictionary = sim.loot[lid_id]
			if ll.pos == cell and ll.opened:
				case_open = true
		for dk in _case_lids[cell]:
			(dk as Node3D).visible = not case_open

func _sync_beute() -> void:
	for lid in sim.loot:
		var l: Dictionary = sim.loot[lid]
		if l.get("leer", false):
			continue  # Dekoobjekt: bleibt als Möbelstück stehen
		if _paint_nodes.has(lid):
			continue  # Gemälde an der Wand: eigene Anzeige über _paint_nodes
		if _auf_platte.has(lid):
			_auf_platte[lid].visible = l.state == "ROOM"
			continue  # Beute auf der Platte: nur das Modell zählt
		var n: MeshInstance3D = _loot_nodes[lid]
		if l.state == "ROOM":
			# Wie im Original: Beute steckt im Objekt (Kasse, Wertschrank), es schwebt nichts im Raum
			n.visible = false
		elif l.state == "CARRIED":
			# Die getragene Beute steckt in der Tasche der Person; die Füllstufe steht im Namensschild
			n.visible = false
		else:
			n.visible = false

# Schaufenster geöffnet: die Scheibe zerbricht, Splitter fallen herab
func _sync_schaufenster() -> void:
	for wcell in _window_nodes:
		var pane: Node3D = _window_nodes[wcell]
		if sim.open_cells.has(wcell) and not _broken.has(wcell):
			_broken[wcell] = true
			pane.visible = false
			_erzeuge_splitter(pane)
	_bewege_splitter(get_process_delta_time())

func _erzeuge_splitter(pane: Node3D) -> void:
	for i in range(14):
		var sh := MeshInstance3D.new()
		var shm := BoxMesh.new()
		var sz_s := randf_range(0.04, 0.12)
		shm.size = Vector3(sz_s, sz_s, sz_s * 0.5)
		sh.mesh = shm
		sh.material_override = _mat(Color(0.8, 0.92, 1.0, 0.8), 0.1, 0.0, 0.3)
		sh.position = pane.global_position + Vector3(randf_range(-0.2, 0.2), randf_range(-0.5, 0.5), randf_range(-0.1, 0.1))
		add_child(sh)
		_shards.append({"node": sh, "vel": Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 1.2), randf_range(-0.6, 0.6))})

func _bewege_splitter(dt: float) -> void:
	var alive: Array = []
	for sh_d in _shards:
		var shn: MeshInstance3D = sh_d.node
		sh_d.vel.y -= 9.8 * dt
		shn.position += sh_d.vel * dt
		shn.rotation += Vector3(3.0, 2.0, 1.0) * dt
		if shn.position.y > -0.2:
			alive.append(sh_d)
		else:
			shn.queue_free()
	_shards = alive

# Behälter geöffnet: Tresortür schwingt auf, Kassenschublade fährt heraus
func _sync_behaelter() -> void:
	for lid in sim.loot:
		var sl: Dictionary = sim.loot[lid]
		var scell := Sim._v2i(sl.pos)
		if not _teil_zu.has(scell):
			continue
		# Ein Teil ersetzt das andere: geschlossen oder offen
		var offen := bool(sl.get("opened", false))
		_teil_zu[scell].visible = not offen
		_teil_offen[scell].visible = offen

# Objekt wird bearbeitet (Dietrich, Brecheisen, Öffnen): das Beutestück am Objekt pulsiert
func _sync_bearbeitung() -> void:
	var t_now := Time.get_ticks_msec() / 1000.0
	for c in sim.crew:
		var act := _current_act(c)
		if act != "TOOL" and act != "OPEN" and act != "CLOSE":
			continue
		var on_id := str(c.plan[c.idx].get("on", ""))
		for lid in sim.loot:
			if str(sim.loot[lid].get("id", "")) == on_id and sim.loot[lid].state == "ROOM" and not sim.loot[lid].get("leer", false):
				var knoten: Node3D = _loot_nodes.get(lid, _auf_platte.get(lid))
				if knoten:
					knoten.scale = Vector3.ONE * (1.0 + 0.15 * absf(sin(t_now * 10.0)))

func _alarm_light(delta: float) -> void:
	if not sim.alarm_active:
		for l in _lamps:
			l.light_color = Color(1.0, 0.86, 0.6) if l.omni_range < 6.5 else Color(1.0, 0.86, 0.6)
		return
	_flash_t += delta
	var on := 0.5 + 0.5 * sin(_flash_t * 7.0)
	for l in _lamps:
		l.light_color = Color(1.0, 0.45 + 0.2 * on, 0.35)
		l.light_energy = 0.9 + 0.5 * on

## Verdachtsring am Boden: füllt sich im Uhrzeigersinn, Farbe nach Zustand.
func _ring_mesh(frac: float) -> ArrayMesh:
	var n := maxi(4, int(48.0 * frac))
	if _ring_cache.has(n):
		return _ring_cache[n]
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in range(n + 1):
		var a := -PI * 0.5 + TAU * frac * float(i) / float(n)
		verts.append(Vector3(cos(a) * 0.42, 0, sin(a) * 0.42))
		verts.append(Vector3(cos(a) * 0.52, 0, sin(a) * 0.52))
	for i in range(n):
		var b := i * 2
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_ring_cache[n] = am
	return am

func _update_sight_and_rings() -> void:
	for g in sim.guards:
		var ring: MeshInstance3D = _ring_nodes[g.id]
		var gp := Vector3(Sim.cu(g.pos).x + 0.5, 0.16, Sim.cu(g.pos).y + 0.5)
		var frac := clampf(float(g.suspicion) / 100.0, 0.0, 1.0)
		if g.state == "IDLE" or g.state == "OUT" or frac <= 0.0:
			ring.visible = false
		else:
			ring.visible = true
			ring.position = _L(gp)
			ring.mesh = _ring_mesh(frac)
			ring.material_override = _mat(STATE_COL3D.get(g.state, Color.WHITE), 0.4, 0.0, 1.5)
		for c in sim.crew:
			var line: MeshInstance3D = _sight_nodes[g.id + "|" + c.id]
			if not sim.guard_sees(g, c):
				line.visible = false
				continue
			var a := _L(Vector3(Sim.cu(g.pos).x + 0.5, 1.2, Sim.cu(g.pos).y + 0.5))
			var b := _L(Vector3(Sim.cu(c.pos).x + 0.5, 1.2, Sim.cu(c.pos).y + 0.5))
			var L := a.distance_to(b)
			if L < 0.05:
				line.visible = false
				continue
			line.visible = true
			(line.mesh as BoxMesh).size = Vector3(0.06, 0.06, L)
			line.position = (a + b) * 0.5
			line.look_at(b, Vector3.UP)

## Höhe des Sichtkegels über dem Boden: Augenhöhe einer Wache (ca. 1,5 m), nicht auf dem Boden.
const KEGEL_HOEHE := 1.5

func _update_cones() -> void:
	# Einfache Darstellung: keine Sichtkegel, Sichtlinien und Ringe (weniger Rechenzeit, übersichtlicher)
	if bool(Game.settings.get("einfach", false)):
		for g in sim.guards:
			_cone_nodes[g.id].visible = false
			_ring_nodes[g.id].visible = false
		for k in _sight_nodes:
			_sight_nodes[k].visible = false
		return
	_update_sight_and_rings()
	for g in sim.guards:
		var cm: MeshInstance3D = _cone_nodes[g.id]
		if g.state == "IDLE" or g.state == "OUT":
			cm.visible = false
			continue
		var key := "%s|%s|%s|%s" % [str(g.pos), str(g.facing), str(g.vision), str(g.state)]
		if _cone_key.get(g.id, "") == key and cm.visible:
			continue
		_cone_key[g.id] = key
		var pts := sim.view_cone(g.pos, g.facing, float(g.vision))
		var verts := PackedVector3Array()
		for pt in pts:
			verts.append(_L(Vector3(pt.x + 0.5, KEGEL_HOEHE, pt.y + 0.5)))
		var idx := PackedInt32Array()
		for i in range(1, pts.size() - 1):
			idx.append_array([0, i, i + 1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		cm.mesh = am
		cm.material_override = _cone_mat(STATE_COL3D.get(g.state, Color.WHITE))
		cm.visible = true

func _refresh_ui() -> void:
	_clock.text = "T+ %s" % Sim.clock(sim.time)
	var parts: Array = []
	match sim.status:
		"RUNNING":
			parts.append(Texte.t("ausf.laeuft"))
		_:
			parts.append(sim.status)
	if sim.countdown >= 0.0:
		parts.append(Texte.t("ausf.polizei_in") % sim.countdown)
	if sim.car.called and not sim.car.present:
		parts.append(Texte.t("ausf.wagen_unterwegs"))
	# Beute in der Statuszeile: wer trägt wie viel (zuverlässig, auch wenn das Namensschild nicht mitzieht)
	parts.append(GameData.beute_text(cfg.target, sim.traeger_map(), Game.wert_stufe(cfg.target.id), GameData.vornamen(sim.crew)))
	var naechster := _naechster_meilenstein()
	if naechster != "":
		parts.append(naechster)
	_status.text = " · ".join(parts)
	var lines: Array = sim.log_lines.slice(max(0, sim.log_lines.size() - 40))
	_log.text = "\n".join(lines)
	if not _funk_gemeldet and lines.size() > 1:  # die erste Zeile ist nur der Beginn
		_funk_gemeldet = true
		UI.kopf_von(_protokoll).button_pressed = true

## Vordere Wand (zur Straße): wird durchlässig, sobald eine Figur im Gebäude ist und ein Zugang offen ist.
## Bei geschlossener Tür bleibt sie fest. Die hintere Wand bleibt immer voll.
func _sync_vordere_wand() -> void:
	var drinnen := false
	var offen := not sim.open_cells.is_empty()
	for c in sim.crew:
		var cp := Sim.cu(c.pos)
		var im_raum := false
		for rect in _innenraeume:
			if RaumLage.im_raum(cp, rect):
				im_raum = true
		drinnen = drinnen or im_raum
		# Hinter der geschlossenen Vorderwand: die Figur bekommt den Umriss, damit sie lesbar bleibt
		var node: Node3D = _crew_nodes[c.id]
		var umriss: Sprite3D = node.get_node("Umriss")
		var rand: Sprite3D = node.get_node("Rand")
		var spr: Sprite3D = node.get_node("Sprite")
		umriss.texture = spr.texture
		rand.texture = _rand_tex(spr.texture)
		umriss.visible = im_raum and not offen
		rand.visible = im_raum and not offen
	# Nur wenn ein Zugang offen ist, kann man hineingehen: bei geschlossener Tür bleibt die Wand fest
	var ziel := GameData.VORDERWAND_DRINNEN if (drinnen and offen) else 0.0
	_ausblend = move_toward(_ausblend, ziel, 0.04)
	for m in _vordere_mats:
		m.set_shader_parameter("ausblend", _ausblend)

## Der nächste Meilenstein des Plans, der noch aussteht: Haupttür, Alarm, dann alle im Auto.
## Nur was der Plan überhaupt vorsieht. Leer, wenn alles erreicht ist.
func _naechster_meilenstein() -> String:
	var tuer_geplant := false
	var alarm_geplant := false
	for c in sim.crew:
		for a in c.plan:
			if str(a.get("t", "")) == "OPEN" and str(a.get("on", "")) == "eingangstuer":
				tuer_geplant = true
			if str(a.get("t", "")) == "TOOL" and sim.panel.has("id") and str(a.get("on", "")) == str(sim.panel.id):
				alarm_geplant = true
	var tuer_offen := false
	for k in sim.open_cells.keys():
		if sim.doors.has(k) and str(sim.doors[k].get("id", "")) == "eingangstuer":
			tuer_offen = true
	if tuer_geplant and not tuer_offen:
		return Texte.t("ausf.naechster") % Texte.t("ms.tuer_offen")
	if alarm_geplant and sim.alarm_active:
		return Texte.t("ausf.naechster") % Texte.t("ms.alarm_aus")
	var im := 0
	for c in sim.crew:
		if c.im_auto:
			im += 1
	if im < sim.crew.size():
		return Texte.t("ausf.naechster") % ("%s (%d/%d)" % [Texte.t("ms.alle_im_auto"), im, sim.crew.size()])
	return ""
