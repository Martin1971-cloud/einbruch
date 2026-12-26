class_name ExecWelt
extends ExecGrund
## Ausführung, Gebäude: Wände, Türen, Fenster, Deko und Etagen aus den Gebäudedaten.
## Die Bausteine stehen in execution_grund.gd.

## Deko: Möbel und Bilder, rein zur Ansicht. Sie gehören nicht zur Beute und blockieren nichts.
func _build_deko(liste: Array) -> void:
	var sb := float(Sim.SUB)
	var holz := Color(0.42, 0.28, 0.17)
	var holz_hell := Color(0.55, 0.4, 0.26)
	for d in liste:
		var r: Array = d.rect
		var x0 := float(r[0]) / sb
		var y0 := float(r[1]) / sb
		var x1 := float(r[2]) / sb
		var y1 := float(r[3]) / sb
		var w := x1 - x0
		var dp := y1 - y0
		var cx := (x0 + x1) * 0.5
		var cz := (y0 + y1) * 0.5
		var v := versatz(r)
		match String(d.kind):
			"tisch":
				# Tisch als Bild wie der Stuhl: ohne Kollision, die Beute liegt darauf
				_moebel_sprite(str(d.get("typ", "tisch")), "sued", Vector3(cx + v.x, 0, cz + v.y))
			"stuhl":
				# Stuhl als Bild (Sitz und Lehne): ohne Kollision, Dekoration blockiert keine Wege.
				# Die Vorderseite zeigt zum Tresen oder Schreibtisch, an dem er steht.
				_moebel_sprite("stuhl", str(d.get("blick", "west")), Vector3(cx + v.x, 0, cz + v.y))
			"regal":
				_box(Vector3(w, 2.0, dp), Vector3(cx, BODEN_OBEN + 1.0, cz), holz, 0.8)
				for hy in [0.6, 1.3]:
					_box(Vector3(w + 0.04, 0.05, dp + 0.04), Vector3(cx, BODEN_OBEN + hy, cz), holz_hell, 0.7)
			"bild":
				_deko_wandbild(d, cx, cz, w, dp)
			"sessel":
				# Sessel als Bild wie der Stuhl: ohne Kollision, Blickrichtung nach den Bildern der Blickrichtung
				_moebel_sprite(str(d.get("typ", "sessel")), str(d.get("blick", "west")), Vector3(cx + v.x, 0, cz + v.y))
			"rundtisch":
				# Runder Tisch: Bild steht auf einem unsichtbaren Körper, der die Wege sperrt
				var tischbreite := minf(w, dp)
				_kollisionskasten(Vector3(tischbreite, GameData.OBJEKT_HOEHE.rundtisch, tischbreite), Vector3(cx, BODEN_OBEN + GameData.OBJEKT_HOEHE.rundtisch * 0.5, cz)).layers = 0
				_moebel_sprite("rundtisch", "sued", Vector3(cx + v.x, 0, cz + v.y))
			"pflanze":
				# Palme im Topf als Bild, wie die übrigen Einrichtungsstücke
				_moebel_sprite(str(d.get("typ", "pflanze")), "sued", Vector3(cx + v.x, 0.0, cz + v.y))
			"kiste":
				_box(Vector3(w, 0.6, dp), Vector3(cx, BODEN_OBEN + 0.3, cz), holz, 0.8)
	return

## Wandbild: flache Bildfläche an der Wand, zeigt in den Raum.
func _deko_wandbild(d: Dictionary, cx: float, cz: float, w: float, dp: float) -> void:
	var bw := maxf(w, 0.04)
	var bd := maxf(dp, 0.04)
	# Wandbild: flache Bildfläche auf der Wand, zeigt in den Raum
	var raum := _building_box(cfg.target).get_center()
	var bild := MeshInstance3D.new()
	var bild_quad := QuadMesh.new()
	# Höhe aus dem Seitenverhältnis des Bildes: der Rahmen wird nicht verzerrt
	var seite := _seitenverhaeltnis(d.get("bild", GameData.GEMAELDE_BILD))
	if bw < bd:
		var zum_raum := 1.0 if cx < raum.x else -1.0
		bild_quad.size = Vector2(bd, bd / seite)
		bild.rotation.y = zum_raum * PI * 0.5
		# Bildfläche liegt an der Wand: vom Wandrand her um den halben Abstand zum Raum versetzt
		bild.position = Vector3(cx - zum_raum * (bw * 0.5 - 0.004), 1.5, cz)
	else:
		var zum_raum_z := 1.0 if cz < raum.y else -1.0
		bild_quad.size = Vector2(bw, bw / seite)
		bild.rotation.y = 0.0 if zum_raum_z > 0.0 else PI
		bild.position = Vector3(cx, 1.5, cz - zum_raum_z * (bd * 0.5 - 0.004))
	bild.mesh = bild_quad
	bild.material_override = _bild_mat(d.get("bild", GameData.GEMAELDE_BILD))
	add_child(bild)

## Wandfuß: drei feste, dunklere Streifen auf dem Boden an der Innenseite der Wand (Stufen statt Verlauf, undurchsichtig).
## Ersetzt den berechneten Schatten am Wandfuß, daher kein Schattenwurf und kein Zackenmuster.
## Außenerkennung über den Grundriss: von außen (Rand) durch alle freien Felder füllen.
## Wände, Türen und Fenster blockieren. Erreichbare Felder gelten als außen.
func _aussen_gitter(spec: Dictionary) -> PackedByteArray:
	var w := int(spec.w)
	var h := int(spec.h)
	var blockiert := PackedByteArray()
	blockiert.resize(w * h)
	for r in spec.paint:
		var code := String(r[4])
		if code == "W" or code == "D" or code == "F":
			for yy in range(clampi(int(r[1]), 0, h), clampi(int(r[3]), 0, h)):
				for xx in range(clampi(int(r[0]), 0, w), clampi(int(r[2]), 0, w)):
					blockiert[yy * w + xx] = 1
	var aussen := PackedByteArray()
	aussen.resize(w * h)
	var schlange := PackedInt32Array()
	for x in range(w):
		for y: int in [0, h - 1]:
			var i: int = y * w + x
			if blockiert[i] == 0 and aussen[i] == 0:
				aussen[i] = 1
				schlange.append(i)
	for y in range(h):
		for x: int in [0, w - 1]:
			var i: int = y * w + x
			if blockiert[i] == 0 and aussen[i] == 0:
				aussen[i] = 1
				schlange.append(i)
	var k := 0
	while k < schlange.size():
		var i: int = schlange[k]
		k += 1
		var x: int = i % w
		var y: int = i / w
		if x > 0 and blockiert[i - 1] == 0 and aussen[i - 1] == 0:
			aussen[i - 1] = 1
			schlange.append(i - 1)
		if x < w - 1 and blockiert[i + 1] == 0 and aussen[i + 1] == 0:
			aussen[i + 1] = 1
			schlange.append(i + 1)
		if y > 0 and blockiert[i - w] == 0 and aussen[i - w] == 0:
			aussen[i - w] = 1
			schlange.append(i - w)
		if y < h - 1 and blockiert[i + w] == 0 and aussen[i + w] == 0:
			aussen[i + w] = 1
			schlange.append(i + w)
	for i in range(w * h):
		if blockiert[i] == 1:
			aussen[i] = 2
	return aussen

## Vom Wandmittelpunkt aus nach der Richtung suchen, bis die erste freie Fläche kommt. True, wenn sie außen liegt.
func _strahl_aussen(g: PackedByteArray, spec: Dictionary, x_t: float, y_t: float, dx: float, dy: float) -> bool:
	var sbf := float(Sim.SUB)
	var w := int(spec.w)
	var h := int(spec.h)
	var t := 0.0
	while t < 1.5:
		var fx := floori((x_t + dx * t) * sbf)
		var fy := floori((y_t + dy * t) * sbf)
		# Verlässt der Strahl das Raster, liegt er außerhalb des Gebäudes (Wände an der Nordkante und Westkante)
		if fx < 0 or fy < 0 or fx >= w or fy >= h:
			return true
		var zelle: int = g[fy * w + fx]
		if zelle != 2:
			return zelle == 1
		t += 1.0 / sbf
	return false

## Waagerechte Wand bei cy: -1 = Außenseite oben (kleiner y), +1 = unten, 0 = innen oder beidseitig.
func _aussen_h(g: PackedByteArray, spec: Dictionary, iv: Array, cy: float) -> int:
	var xm: float = (float(iv[0]) + float(iv[1])) * 0.5
	var oben := _strahl_aussen(g, spec, xm, cy, 0.0, -1.0)
	var unten := _strahl_aussen(g, spec, xm, cy, 0.0, 1.0)
	if oben and not unten:
		return -1
	if unten and not oben:
		return 1
	return 0

## Senkrechte Wand bei cx: -1 = Außenseite links, +1 = rechts.
func _aussen_v(g: PackedByteArray, spec: Dictionary, iv: Array, cx: float) -> int:
	var ym: float = (float(iv[0]) + float(iv[1])) * 0.5
	var links := _strahl_aussen(g, spec, cx, ym, -1.0, 0.0)
	var rechts := _strahl_aussen(g, spec, cx, ym, 1.0, 0.0)
	if links and not rechts:
		return -1
	if rechts and not links:
		return 1
	return 0

## Wandstück: innen Stein, außen Ziegel. Außenwände werden in zwei Hälften geteilt (keine gemeinsamen Flächen = kein Flimmern).
## Vorderwand (zur Straße): die Raumseite nimmt das Material "wand_vorn", sonst wie die übrigen Wände.
func _wand_stueck(size: Vector3, pos: Vector3, achse: int, aussen: int, vorn := false) -> Array:
	var innen := GameData.oberflaeche(cfg.target, "wand")
	if vorn:
		innen = GameData.oberflaeche(cfg.target, "wand_vorn", innen)
	if aussen == 0:
		return [_box_m(size, pos, _wand_mat(innen), false)]
	# Außenwand: ein Körper mit Außenmaterial. Die Raumseite bekommt eine dünne Fläche mit Innenmaterial,
	# damit man von innen die Innenwand sieht und keine Naht entsteht.
	var kasten := _box_m(size, pos, _wand_mat(GameData.oberflaeche(cfg.target, "aussen")), false)
	var t: float = size[achse]
	var raum := -aussen   # Richtung zum Raum
	var flaeche := MeshInstance3D.new()
	var quad := QuadMesh.new()
	var breite_flaeche: float = size.x if achse == 2 else size.z
	quad.size = Vector2(breite_flaeche, size.y)
	flaeche.mesh = quad
	flaeche.material_override = _wand_mat(innen)
	var off := Vector3.ZERO
	off[achse] = float(raum) * (t * 0.5 + 0.003)
	flaeche.position = pos + off
	if achse == 2:
		flaeche.rotation.y = 0.0 if raum > 0 else PI
	else:
		flaeche.rotation.y = PI * 0.5 if raum > 0 else -PI * 0.5
	add_child(flaeche)
	return [kasten, flaeche]

## Gebäude in der Nacht bauen: Umgebung, Kamera, Außenbereich, Beute, Etagen, Figuren und Fluchtwagen.
func _build_world() -> void:
	var fine_on: bool = cfg.target.has("fine")
	_baue_umgebung()
	_baue_kamera()
	_baue_aussen(fine_on)
	_baue_strassenlaternen()
	# Warme Deckenlichter über den Räumen
	for room in cfg.target.get("rooms", []):
		_lamp(Vector3(room.pos[0] + 0.5, 2.8, room.pos[1] + 0.5), Color(1.0, 0.86, 0.6), 1.1, 6.0)
	if fine_on:
		_build_fine(Sim.fine_spec(cfg.target))
		_build_deko(GameData.DEKO.get(str(cfg.target.get("id", "")), []))
		_build_lichter(cfg.target.get("lichter", []))
	_build_extras()
	_baue_beute(fine_on)
	_baue_etagen()
	_baue_bodenschatten()
	_baue_figuren()
	_baue_fluchtwagen()


## Nachtstimmung, Hintergrund und Mondlicht.
func _baue_umgebung() -> void:
	# Nachtstimmung mit warmem Museumslicht, Bloom und Schatten
	var env := Environment.new()
	# Hintergrundbild hinter der 3D-Szene (CanvasLayer ganz unten), die Szene selbst ist transparent
	env.background_mode = Environment.BG_CANVAS
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -1
	add_child(bg_layer)
	var bg_pic := UI.backdrop("res://assets/art/bg_hafen_nacht.webp")
	bg_pic.modulate = Color(0.62, 0.64, 0.7)   # dezent: etwas abgedunkelt, damit Gebäude und Figuren im Vordergrund stehen
	bg_layer.add_child(bg_pic)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.52)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC  # warme Lampen laufen weich aus statt zu überstrahlen
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.0
	# Verschattung in Ecken und indirektes Licht von den angestrahlten Flächen (nur Forward+)
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 2.5
	env.ssil_enabled = true
	env.ssil_intensity = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Mondlicht von oben-links, kühl und schwach
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-62, 28, 0)
	moon.light_color = Color(0.7, 0.8, 1.0)
	moon.light_energy = 0.6
	moon.shadow_enabled = false
	add_child(moon)


## Kamera auf das Gebäude ausrichten: Mitte und Größe aus dem Grundriss (in Feldern).
func _baue_kamera() -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = CAM_FOV
	add_child(cam)
	_cam = cam
	# Kamera auf das Gebäude ausrichten: Mitte und Größe aus dem Grundriss (in Feldern)
	var box := _building_box(cfg.target)
	var ext := box.size
	var aspect := 1.78
	var dz_cam := 0.0
	if cfg.target.get("floors", []).size() > 1:
		dz_cam = float(cfg.target.floors[1].rows[0]) - float(cfg.target.floors[0].rows[0])
	ext.y -= dz_cam
	# Abstand um das Gebäude knapp: es füllt das Bild besser aus (vorher 1,6)
	# Mehrgeschossige Gebäude sind höher und brauchen mehr Abstand, damit die Etagen ganz ins Bild passen
	var etagen := maxi(1, cfg.target.get("floors", []).size())
	var sichtbar := clampf(maxf(ext.y * 1.15, ext.x * 1.15 / aspect), 8.0, 40.0) * (1.0 + 0.4 * (etagen - 1))
	_cam_dist = _cam_abstand(sichtbar)
	cam.make_current()


## Außenbereich aus dem Grundriss: Boden und Wände je Feld. Mit feinem Grundriss kommen Wände und Türen aus den Rechtecken.
func _baue_aussen(fine_on: bool) -> void:
	var rows: Array = cfg.target.map
	var h := rows.size()
	for y in range(h):
		var row: String = rows[y]
		for x in range(row.length()):
			var t := row.substr(x, 1)
			# Mit feinem Grundriss kommen Wände, Türen und Vitrinen aus den Rechtecken (unten), hier nur der Außenbereich
			if fine_on and t != "o":
				continue
			var p := Vector3(x + 0.5, 0, y + 0.5)
			var tone := 0.97 + 0.04 * sin(float(x * 7 + y * 13))
			match t:
				"W":
					_box(Vector3(1, WALL_H, 1), p + Vector3(0, WALL_H * 0.5, 0), Color(0.2, 0.24, 0.34) * tone, 0.9)
					_box(Vector3(1.04, 0.12, 1.04), p + Vector3(0, WALL_H + 0.06, 0), Color(0.42, 0.47, 0.6), 0.5)
				"F":
					_box(Vector3(1, WALL_H, 1), p + Vector3(0, WALL_H * 0.5, 0), Color(0.2, 0.24, 0.34), 0.9)
					# Schaufenster bis zum Boden: die Glasfläche beginnt auf der Straßenebene und endet unter dem Sturz
					_box(Vector3(0.82, WALL_H - 0.4, 0.5), p + Vector3(0, (WALL_H - 0.4) * 0.5, 0), Color(0.45, 0.8, 1.0), 0.05, 0.0, 0.5)
					_box(Vector3(0.9, 0.08, 0.6), p + Vector3(0, WALL_H - 0.4, 0), Color(0.5, 0.45, 0.4), 0.6)
				"D":
					_box(Vector3(1, 0.1, 1), p + Vector3(0, 0.05, 0), Color(0.5, 0.42, 0.33) * tone, 0.6)
					_door_nodes[Vector2i(x, y)] = _box(Vector3(0.22, 2.1, 1.0), p + Vector3(0, 1.05, 0), Color(0.42, 0.26, 0.14), 0.5)
					_cyl(0.05, 0.05, p + Vector3(0.14, 1.05, 0.3), Color(0.9, 0.75, 0.35), 0.2, 1.0).rotation_degrees.z = 90
				"o":
					pass   # Außenbereich: kein eigener Sockel, die Straße des Hintergrunds bleibt sichtbar
				_:
					_box_m(Vector3(1, 0.1, 1), p + Vector3(0, 0.05, 0), _boden_mat(tone), false)


## Straßenlaternen an den Ecken des Gebäudes, auf dem Gehweg davor.
func _baue_strassenlaternen() -> void:
	# Straßenlaternen an den äußeren Ecken des Gebäudekomplexes, auf dem Gehweg davor: innen stünde die Vorderwand vor dem Mast
	var lamp_box := _building_box(cfg.target)
	var lamp_corners := [
		Vector3(lamp_box.position.x - 0.5, 0, lamp_box.position.y - 0.5),
		Vector3(lamp_box.end.x + 0.5, 0, lamp_box.position.y - 0.5),
		Vector3(lamp_box.end.x + 0.5, 0, lamp_box.end.y + 0.5),
		Vector3(lamp_box.position.x - 0.5, 0, lamp_box.end.y + 0.5),
	]
	for lp in lamp_corners:
		_cyl(0.07, 3.0, lp + Vector3(0, 1.5, 0), Color(0.1, 0.1, 0.12), 0.5, 0.6)
		_cyl(0.2, 0.2, lp + Vector3(0, 3.1, 0), Color(1.0, 0.85, 0.55), 0.3, 0.0, 3.0)
		_lamp(lp + Vector3(0, 3.0, 0), Color(1.0, 0.82, 0.5), 1.4, 7.0)


## Beute: Vitrinen mit Sockel und Beutewürfel. Deko ohne Beute bekommt keinen Würfel.
func _baue_beute(fine_on: bool) -> void:
	# Beute: mit feinem Grundriss ist die Vitrine selbst ein Rechteck, sonst ein Sockel mit Absperrung
	for l in cfg.target.loot:
		var lp := Vector3(l.pos[0] + 0.5, 0, l.pos[1] + 0.5)
		if l.get("wall", false):
			continue  # Gemälde hängt als Bild an der Wand (_baue_gemaelde)
		if cfg.target.get("bild_unter", {}).has(l.id):
			continue  # Beute auf einer Platte: das Modell baut _baue_tisch_mit_beute
		if l.get("leer", false):
			# Dekoobjekt: genau wie eine Vitrine gebaut (Kachel im Grundriss, ohne feinen Grundriss der Sockel), aber ohne Beute-Würfel
			if not fine_on:
				_box(Vector3(0.7, 0.9, 0.7), lp + Vector3(0, 0.45, 0), Color(0.93, 0.9, 0.86), 0.25)
				for off in [Vector3(0.6, 0, 0.6), Vector3(-0.6, 0, 0.6), Vector3(0.6, 0, -0.6), Vector3(-0.6, 0, -0.6)]:
					_cyl(0.04, 0.9, lp + off + Vector3(0, 0.45, 0), Color(0.85, 0.7, 0.3), 0.2, 1.0)
			continue
		if not fine_on:
			_box(Vector3(0.7, 0.9, 0.7), lp + Vector3(0, 0.45, 0), Color(0.93, 0.9, 0.86), 0.25)
		# Beute auf dem Samt der Vitrine: ihr Icon, zur Kamera gedreht
		var n := _beute_icon(str(GameData.ITEMS[l.id].icon), lp + Vector3(0, 0.8, 0))
		_in_etage_heben(n)
		_loot_nodes[l.id] = n
		if not fine_on:
			for off in [Vector3(0.6, 0, 0.6), Vector3(-0.6, 0, 0.6), Vector3(0.6, 0, -0.6), Vector3(-0.6, 0, -0.6)]:
				_cyl(0.04, 0.9, lp + off + Vector3(0, 0.45, 0), Color(0.85, 0.7, 0.3), 0.2, 1.0)


## Beute-Icon: ein Bild, das immer zur Kamera zeigt. Die Icons stammen aus den Gegenständen (gegenstaende.json).
func _beute_icon(icon: String, pos: Vector3) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	var mat := _bild_mat("res://assets/icons/loot/%s.png" % icon)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


## Etagen: feste Teile den Etagen zuordnen, obere Etagen anheben und die Kamera auf die Mitte setzen.
func _baue_etagen() -> void:
	# Gebäude-Breite (Felder) für die Etagensicht
	_bx0 = 1e9
	_bx1 = -1e9
	var mrows: Array = cfg.target.map
	for my in range(mrows.size()):
		var mrow: String = mrows[my]
		for mx in range(mrow.length()):
			if mrow.substr(mx, 1) != "o":
				_bx0 = minf(_bx0, float(mx))
				_bx1 = maxf(_bx1, float(mx + 1))
	# Feste Teile des Gebäudes der Etage zuordnen und die oberen Etagen anheben (gestapelter Grundriss -> Höhe)
	for ch in get_children():
		if not (ch is Node3D) or ch is Light3D or ch is Camera3D or _loot_nodes.values().has(ch) or _paint_nodes.values().has(ch) or _auf_platte.values().has(ch) or ch == _siren:
			continue
		var fi := -1
		var cp: Vector3 = (ch as Node3D).position
		# Netze mit absoluten Koordinaten (Treppen) liegen im Ursprung. Ihre Etage kommt aus der Mitte des Netzes.
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null:
			cp = (ch as Node3D).transform * (ch as MeshInstance3D).get_aabb().get_center()
		if cfg.target.get("floors", []).size() > 0 and cp.x >= _bx0 and cp.x <= _bx1 and not (ch is MeshInstance3D and _is_ground(ch)):
			fi = _floor_idx_z(cp.z)
		_static_floor[ch] = fi
		if fi > 0:
			(ch as Node3D).position = cp + _lift_for_floor(fi)
			_etagen_versatz[ch] = fi
	for l in _lamps:
		var lp3: Vector3 = l.position
		if cfg.target.get("floors", []).size() > 0 and lp3.x >= _bx0 and lp3.x <= _bx1:
			var lf := _floor_idx_z(lp3.z)
			if lf > 0:
				l.position = lp3 + _lift_for_floor(lf)
				_etagen_versatz[l] = lf
	_cam_mid = Vector2(_building_box(cfg.target).get_center().x, _building_box(cfg.target).get_center().y)
	var bb := _building_box(cfg.target)
	if cfg.target.get("floors", []).size() > 1:
		var dz := float(cfg.target.floors[1].rows[0]) - float(cfg.target.floors[0].rows[0])
		_cam_mid = Vector2(bb.get_center().x, (bb.position.y + bb.end.y - dz) * 0.5)
	_cam.transform = _cam_pose(Vector3(_cam_mid.x, 0.0, _cam_mid.y), _cam_dist)
	_cam_home = _cam.transform


## Team und Wachen als Pixelfiguren, dazu Sichtkegel und Sichtlinien.
func _baue_figuren() -> void:
	# Team und Wachen als Pixelfiguren (Sprites), die zur Kamera ausgerichtet sind
	for c in cfg.team:
		var node := _figure("crew_" + c.id)
		add_child(node)
		_crew_nodes[c.id] = node
	for g in sim.guards:
		var key: String = g.bild
		var gnode := _figure(key)
		gnode.visible = false
		add_child(gnode)
		_guard_nodes[g.id] = gnode
	for g in sim.guards:
		var cm := MeshInstance3D.new()
		cm.material_override = _cone_mat(Color(0.5, 0.5, 0.5))
		add_child(cm)
		_cone_nodes[g.id] = cm
		var ring := MeshInstance3D.new()
		add_child(ring)
		_ring_nodes[g.id] = ring
		for c in cfg.team:
			var line := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.06, 0.06, 1.0)
			line.mesh = bm
			line.material_override = _mat(Color(1.0, 0.88, 0.25), 0.3, 0.0, 2.0)
			line.visible = false
			add_child(line)
			_sight_nodes[g.id + "|" + c.id] = line


## Fluchtwagen mit Scheinwerfern am Ausgang, außerhalb des Gebäudes.
func _baue_fluchtwagen() -> void:
	# Fluchtwagen mit Scheinwerfern am Ausgang
	var ex := Sim._v2i(cfg.target.points.fluchtwagen)
	var car := Node3D.new()
	# Fahrzeug als Seitenbild (Front in +x), 4,2 m breit wie das Bild lang ist; Fuß auf dem Boden
	var bild: Texture2D = load(str(cfg.car.seite))
	var sp := Sprite3D.new()
	sp.texture = bild
	sp.pixel_size = 4.2 / float(bild.get_width())
	sp.position = Vector3(0, float(bild.get_height()) * sp.pixel_size * 0.5, 0)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED   # volle Ausrichtung zur Kamera: die Kamera schaut von oben, senkrechte Bilder wären sonst gestaucht
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	car.add_child(sp)
	# Der Wagen steht nach außen versetzt, damit die Figuren davor stehen und nicht im Blech verschwinden
	var center := Vector2(float(cfg.target.map[0].length()) * 0.5, float(cfg.target.map.size()) * 0.5)
	var out := Vector2(signf(float(ex.x) - center.x), signf(float(ex.y) - center.y))
	if absf(out.x) >= absf(out.y):
		out = Vector2(out.x, 0.0)
	else:
		out = Vector2(0.0, out.y)
	# Der Wagen steht außerhalb des Gebäudes, Front zum Gebäude
	# Vom Gebäuderand aus: halbe Wagenlänge (2,1 m) plus 0,5 m Abstand, damit der Wagen die Außenwand nicht berührt
	var umriss := _building_box(cfg.target)
	var rand := Vector2(ex.x + 0.5, ex.y + 0.5)
	if out.x < 0.0:
		rand.x = umriss.position.x
	elif out.x > 0.0:
		rand.x = umriss.end.x
	if out.y < 0.0:
		rand.y = umriss.position.y
	elif out.y > 0.0:
		rand.y = umriss.end.y
	car.position = Vector3(rand.x + out.x * 2.6, 0, rand.y + out.y * 2.6)
	if absf(out.y) > 0.0:
		car.rotation_degrees.y = 90.0
	if out.x > 0.0:
		car.rotation_degrees.y = 180.0
	add_child(car)
	_car_node = car
	_car_node.visible = false


## Eine Tür liegt an der Außenkante, wenn ein Nachbarfeld außen ist (Zeichen "o" in der Karte).
## Außenseite einer Wand an dieser Zelle: Vorzeichen entlang der Wandnormale (+1 oder -1), 0 wenn innen.
## Außenseite eines Wandteils im Feld c: -1 oder +1 entlang der Achse, 0 wenn unklar. Dieselbe Erkennung
## wie bei den Wänden (Flutung von außen), damit der Vorplatz vor einer Tür als außen zählt und nicht nur "o".
func _aussen_seite(c: Vector2i, achse: int) -> int:
	if achse == 2:
		return _aussen_h(_aussen_g, _aussen_spec, [float(c.x), float(c.x + 1)], float(c.y) + 0.5)
	return _aussen_v(_aussen_g, _aussen_spec, [float(c.y), float(c.y + 1)], float(c.x) + 0.5)

## Gebäude aus dem feinen Grundriss: jedes Rechteck wird ein Körper (Maße in Feldern).
## Umriss des Gebäudes in Feldkoordinaten: aus dem feinen Grundriss, sonst aus der Karte.
func _building_box(target: Dictionary) -> Rect2:
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	if target.has("fine"):
		var sb := float(Sim.SUB)
		for r in Sim.fine_spec(target).paint:
			if String(r[4]) == ".":
				continue
			mn = Vector2(minf(mn.x, float(r[0]) / sb), minf(mn.y, float(r[1]) / sb))
			mx = Vector2(maxf(mx.x, float(r[2]) / sb), maxf(mx.y, float(r[3]) / sb))
	else:
		var rows: Array = target.map
		for y in range(rows.size()):
			var row: String = rows[y]
			for x in range(row.length()):
				if row.substr(x, 1) != "o":
					mn = Vector2(minf(mn.x, x), minf(mn.y, y))
					mx = Vector2(maxf(mx.x, x + 1.0), maxf(mx.y, y + 1.0))
	if mn.x > mx.x:
		return Rect2(0, 0, 20, 12)
	# Mit Rand um das Gebäude
	return Rect2(mn - Vector2(1.5, 1.5), (mx - mn) + Vector2(3.0, 3.0))

## Seitenverhältnis (Breite : Höhe) eines Bildes, damit Wandbilder nicht verzerrt werden.
func _seitenverhaeltnis(pfad: String) -> float:
	var tex := load(pfad) as Texture2D
	return float(tex.get_width()) / float(tex.get_height())


## Stahltüren grau, Alarmpanel mit Lampe an der Wand des Raumes.
func _build_extras() -> void:
	# Gemälde an der Wand: verschwindet, sobald es abgenommen ist (siehe execution_anzeige)
	for l in cfg.target.loot:
		if bool(l.get("wall", false)):
			_baue_gemaelde(l)
	for cell in sim.doors:
		if str(sim.doors[cell].get("kind", "")) == "stahl" and _door_nodes.has(cell):
			var leaf := (_door_nodes[cell] as Node3D).get_child(0) as MeshInstance3D
			var stahl := _mat(Color(0.5, 0.52, 0.56), 0.35, 0.8)
			leaf.material_override = stahl
	if sim.panel.has("pos"):
		_baue_panel(sim.panel.pos)
	# Scheinwerfer (Testgebäude: am Eingang), leuchten bei Alarm
	for p in cfg.target.get("scheinwerfer", []):
		var sp := SpotLight3D.new()
		sp.position = Vector3(p[0] + 0.5, 3.2, p[1] + 0.5)
		_in_etage_heben(sp)
		sp.rotation_degrees = Vector3(-80, 0, 0)
		sp.spot_range = 14.0
		sp.spot_angle = 32.0
		sp.light_energy = 0.0
		sp.light_color = Color(1.0, 0.95, 0.8)
		add_child(sp)
		_spots.append(sp)
	# Sirene auf dem Dach (Alarmanlage): blinkt und dreht sich bei Alarm
	if cfg.target.has("sirene"):
		var sr: Array = cfg.target.sirene
		_siren = _box(Vector3(0.4, 0.22, 0.4), Vector3(sr[0] + 0.5, 2.6, sr[1] + 0.5), Color(0.9, 0.2, 0.2), 0.3, 0.0, 0.0)
		_in_etage_heben(_siren)

## Gemälde an der Wand als Bildfläche (3D-Rahmen als Bild).
func _baue_gemaelde(l: Dictionary) -> void:
	var bild := str(l.get("bild", GameData.GEMAELDE_BILD))
	var pp := Vector3(l.pos[0] + 0.5, 0, l.pos[1] + 0.5)
	var gemaelde := MeshInstance3D.new()
	var quad := QuadMesh.new()
	var breite := float(l.get("breite", 0.9))
	quad.size = Vector2(breite, breite / _seitenverhaeltnis(bild))
	gemaelde.mesh = quad
	gemaelde.material_override = _bild_mat(bild)
	# Die Bildfläche hängt an der Wand, die der Editor für das Feld bestimmt hat (wand_blick), und zeigt in den Raum
	var feld := Vector2i(int(l.pos[0]), int(l.pos[1]))
	match GebaeudeBeute.wand_blick(cfg.target, feld):
		"ost":
			gemaelde.rotation.y = PI * 0.5
			gemaelde.position = Vector3(pp.x - 0.46, 1.5, pp.z)
		"west":
			gemaelde.rotation.y = -PI * 0.5
			gemaelde.position = Vector3(pp.x + 0.46, 1.5, pp.z)
		"nord":
			gemaelde.rotation.y = PI
			gemaelde.position = Vector3(pp.x, 1.5, pp.z + 0.46)
		_:
			gemaelde.position = Vector3(pp.x, 1.5, pp.z - 0.46)
	add_child(gemaelde)
	_paint_nodes[l.id] = gemaelde
	_in_etage_heben(gemaelde)

## Alarm-Steuerkasten an der Wand vor dem Eingang: Gehäuse, Lampe und Klappe.
func _baue_panel(pc: Vector2i) -> void:
	var pp := Vector3(pc.x + 0.5, 0, pc.y + 0.5)
	_box(Vector3(0.5, 0.9, 0.16), pp + Vector3(0, 0.45, 0), Color(0.3, 0.32, 0.36), 0.4, 0.3)
	_panel_led = _box(Vector3(0.12, 0.12, 0.05), pp + Vector3(0, 0.75, -0.1), Color(0.2, 0.9, 0.3), 0.3, 0.0, 0.2)
	# Steuerkasten-Klappe vor dem Panel: an der Unterkante gelenkt
	_panel_flap = Node3D.new()
	_panel_flap.position = Vector3(pp.x, 0.0, pp.z - 0.09)
	add_child(_panel_flap)
	var flap := MeshInstance3D.new()
	var fbm := BoxMesh.new()
	fbm.size = Vector3(0.44, 0.7, 0.03)
	flap.mesh = fbm
	flap.material_override = _mat(Color(0.5, 0.52, 0.56), 0.4, 0.5)
	flap.position = Vector3(0, 0.45, 0)
	_panel_flap.add_child(flap)

func _build_fine(spec: Dictionary) -> void:
	_build_walls(spec)
	_build_gehwege(cfg.target.get("vorplatz_rechtecke", []))
	var treppenfelder := _treppenfelder(spec.paint)
	var wandzellen := _wand_zellen(GameData.wand_bloecke(spec.paint))
	for r in spec.paint:
		_baue_feld(r, treppenfelder, wandzellen)

## Alle Felder, die zu einer Treppe gehören. Aufeinanderfolgende Felder sind eine einzige Treppe.
func _treppenfelder(paint: Array) -> Dictionary:
	var sb := float(Sim.SUB)
	var felder := {}
	for r in paint:
		if String(r[4]) == "T":
			for fy in range(floori(float(r[1]) / sb), ceili(float(r[3]) / sb)):
				for fx in range(floori(float(r[0]) / sb), ceili(float(r[2]) / sb)):
					felder[Vector2i(fx, fy)] = true
	return felder

## Rechteck eines Grundrissfelds in Welt-Einheiten (Sim.SUB Teile pro Feld).
func _feld_grenzen(r: Array) -> Rect2:
	var sb := float(Sim.SUB)
	var x0 := float(r[0]) / sb
	var y0 := float(r[1]) / sb
	return Rect2(x0, y0, float(r[2]) / sb - x0, float(r[3]) / sb - y0)

func _mitte3(feld: Rect2) -> Vector3:
	return Vector3(feld.get_center().x, 0, feld.get_center().y)

func _sz3(feld: Rect2) -> Vector3:
	return Vector3(feld.size.x, 0.1, feld.size.y)

## Anker eines Objekts: das Feld, in dem die Mitte des Rechtecks liegt.
func _feld_anker(r: Array) -> Vector2i:
	return Vector2i(floori((float(r[0]) + float(r[2])) * 0.5 / Sim.SUB), floori((float(r[1]) + float(r[3])) * 0.5 / Sim.SUB))

func _baue_feld(r: Array, treppenfelder: Dictionary, wandzellen: Array) -> void:
	var feld := _feld_grenzen(r)
	var p := _mitte3(feld)
	var sz := _sz3(feld)
	var code := String(r[4])
	# Jedes Feld bekommt eine Bodenplatte, auch unter Wänden, Fenstern, Türen, Vitrinen, Safes, Kasse und Treppen.
	# Sonst sieht man vor einem Fenster und an den Wänden die dunkle Leere durch den Boden.
	_box_m(Vector3(sz.x, 0.1, sz.z), p + Vector3(0, 0.05, 0), _belag_fuer_feld(r, 0.97), false)
	match code:
		".":
			_innenraeume.append([feld.position.x, feld.position.y, feld.end.x, feld.end.y])
		"W":
			pass  # Wände werden unten als durchgehende Stücke gebaut (_build_walls)
		"T":
			_baue_treppe(r, feld, treppenfelder, wandzellen)
		"F":
			_baue_fenster(r, feld)
		"D":
			_baue_tuer(r, feld)
		"G", "R", "P", "Z", "E", "U", "L", "M", "N", "V", "X", "Y", "A":
			# Möbel ohne Beute wie die Vitrine: Bild in der Blickrichtung der Vorderseite, steht auf der Mitte des Grundrisses
			_moebel_zeile(r, code)
		"H":
			_baue_theke(r, feld)
		"K":
			# Kasse als Aufsatz auf der Theke: steht auf der Oberkante der Theke
			_objekt_hoch(GameData.KASSE_AUFSATZ_BILD, p, GameData.OBJEKT_HOEHE.kasse, _kasse_ablage(r))
		"C":
			_baue_vitrine(r, feld)
		"S":
			_baue_tresor(r, feld)

## Treppe: unten steigt sie bis zur nächsten Etage, oben liegt nur das Podest mit dem Abgang.
## Nur das erste Feld einer Treppe baut sie, es erfasst die ganze Länge.
func _baue_treppe(r: Array, feld: Rect2, treppenfelder: Dictionary, wandzellen: Array) -> void:
	var kopf := Vector2i(floori(feld.position.x), floori(feld.position.y))
	if treppenfelder.has(kopf + Vector2i(0, -1)):
		return
	var laenge := 1
	while treppenfelder.has(kopf + Vector2i(0, laenge)):
		laenge += 1
	# Liegt links eine Wand, reicht die Treppe bis an deren Fläche (die Wand steht innerhalb ihres Feldes).
	var links := feld.position.x - WALL_T if wandzellen.has(Vector2i(kopf.x - 1, kopf.y)) else feld.position.x
	var treppe_p := Vector3((links + feld.end.x) * 0.5, 0, feld.position.y + laenge * 0.5)
	if _floor_idx_z(_mitte3(feld).z) == 0:
		_treppe_steigend(treppe_p, feld.end.x - links, laenge, int(r[5]) if r.size() > 5 else 0)
	else:
		_treppe_abgang(treppe_p, feld.end.x - links, laenge)

func _baue_fenster(r: Array, feld: Rect2) -> void:
	var p := _mitte3(feld)
	var anc_w := _feld_anker(r)
	var fsz := _wand_groesse(_sz3(feld), anc_w)
	# Dicke wie die Wand (WAND_DICKE_3D), nicht die sichtbare Wandstärke: sonst ist der Sturz dünner als die Wand
	if fsz.x > fsz.z:
		fsz.z = WAND_DICKE_3D
	else:
		fsz.x = WAND_DICKE_3D
	# Die Richtung kommt aus der Wandlage (fsz), nicht aus der Form des Rechtecks: ein Fenster über einem Feld ist quadratisch.
	var fenster_entlang_x: bool = fsz.x > fsz.z
	var brust := GameData.FENSTER_BRUSTHOEHE
	var sturz := GameData.FENSTER_STURZHOEHE
	# Wand unter der Fensterbank und über dem Sturz, sonst sieht man durch die Öffnung bis zum Boden
	var fenster_achse := 2 if fenster_entlang_x else 0
	var fenster_aussen := _aussen_seite(anc_w, fenster_achse)
	var fenster_vorn := _ist_vorderwand_zeile(anc_w.y)
	var fenster_wand := _wand_stueck(Vector3(fsz.x, brust, fsz.z), p + Vector3(0, brust * 0.5, 0), fenster_achse, fenster_aussen, fenster_vorn)
	fenster_wand += _wand_stueck(Vector3(fsz.x, WALL_H - sturz, fsz.z), p + Vector3(0, sturz + (WALL_H - sturz) * 0.5, 0), fenster_achse, fenster_aussen, fenster_vorn)
	if fenster_vorn:
		_zu_vorderwand(fenster_wand)
	# Die Scheibe füllt die ganze Öffnung zwischen Fensterbank und Sturz: sonst sieht man Lücken neben dem Glasmodell
	var scheibe_h := GameData.FENSTER_STURZHOEHE - GameData.FENSTER_BRUSTHOEHE
	var scheibe_size := Vector3(fsz.x, scheibe_h, 0.08) if fenster_entlang_x else Vector3(0.08, scheibe_h, fsz.z)
	var scheibe := _box(scheibe_size, p + Vector3(0, brust + scheibe_h * 0.5, 0), Color(0.6, 0.85, 1.0), 0.05, 0.0, 0.3)
	(scheibe.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(scheibe.material_override as StandardMaterial3D).albedo_color.a = 0.25
	# Fensterflügel mit Glas aus dem Modell; das Glas verschwindet beim Aufbrechen (siehe execution_anzeige)
	_window_nodes[anc_w] = _fenster_modell(p, fenster_entlang_x, fsz)

func _baue_tuer(r: Array, feld: Rect2) -> void:
	var p := _mitte3(feld)
	# Schlüssel wie in der Simulation (door_key): die Mitte des Türrechtecks kann in der Nachbarzelle liegen
	var anc := sim.door_key(Vector2i(floori((float(r[0]) + float(r[2])) * 0.5), floori((float(r[1]) + float(r[3])) * 0.5)))
	var dsz := _wand_groesse(_sz3(feld), anc)
	# Türblatt 1,0 m breit, in der Öffnung
	if dsz.x > dsz.z:
		dsz.x = 1.0
	else:
		dsz.z = 1.0
	var along_x: bool = dsz.x > dsz.z
	# Zarge und Blatt kommen aus dem Modell; das Blatt schwingt am Scharnier (siehe _tuer_scharnier)
	_door_nodes[anc] = _tuer_scharnier(p, along_x, _tuer_eintrag(anc))
	# Wand über der Tür bis zur Decke: ohne sie sähe man in den Hohlraum über dem Blatt
	var sturz_h := WALL_H - (0.1 + DOOR_H + 0.09)
	# Der Sturz ist so tief wie die Wand, sonst bleibt die Oberkante über der Tür offen
	var sturz_size := Vector3(dsz.x, sturz_h, WAND_DICKE_3D) if along_x else Vector3(WAND_DICKE_3D, sturz_h, dsz.z)
	# Sturz wie ein Wandstück: außen Backstein, innen Putz; die Außenseite kommt aus der Karte
	var sturz_achse := 2 if along_x else 0
	var sturz_vorn := _ist_vorderwand_zeile(anc.y)
	var sturz := _wand_stueck(sturz_size, p + Vector3(0, 0.1 + DOOR_H + 0.09 + sturz_h * 0.5, 0), sturz_achse, _aussen_seite(anc, sturz_achse), sturz_vorn)
	# Der Sturz über einer Tür an der Vorderseite gehört zur Vorderwand und blendet mit aus
	if sturz_vorn:
		_zu_vorderwand(sturz)
		# Krone über dem Sturz, damit die Oberkante auf gleicher Höhe wie die übrige Wand endet
		var krone_sturz := _box_m(Vector3(sturz_size.x, 0.08, sturz_size.z), p + Vector3(0, WALL_H + 0.04, 0), _wand_mat(GameData.oberflaeche(cfg.target, "aussen")), false)
		_zu_vorderwand([krone_sturz])
	# Schwelle auf Bodenhöhe: schließt die Öffnung unten, sonst sieht man durch den Spalt unter dem Blatt den Boden
	var jamb_col := Color(0.12, 0.1, 0.09)
	var schwelle := Vector3(dsz.x, 0.01, WAND_DICKE_3D) if along_x else Vector3(WAND_DICKE_3D, 0.01, dsz.z)
	_box(schwelle, p + Vector3(0, 0.005, 0), jamb_col, 0.8)

func _baue_theke(r: Array, feld: Rect2) -> void:
	var p := _mitte3(feld)
	var sz := _sz3(feld)
	# Theke: Holzkörper 1 x 3 Felder. Die Deckfläche trägt das Bild der Theke, dessen Seitenverhältnis 1 : 3 genau dem Grundriss entspricht
	var theke := _kollisionskasten(Vector3(sz.x, GameData.OBJEKT_HOEHE.H, sz.z), p + Vector3(0, BODEN_OBEN + GameData.OBJEKT_HOEHE.H * 0.5, 0), Color(0.36, 0.22, 0.13))
	# Gebäude mit eigenem Theke-Bild zeigen ein stehendes Möbelbild, der Körper bleibt dann unsichtbar (nur Kollision)
	if cfg.target.get("typ_fuer_code", {}).has("H"):
		_moebel_darstellen(_typ_fuer_code("H"), r, _theken_blick(r, sz))
	else:
		theke.layers = 1
		add_child(_schatten(p + Vector3(0, BODEN_OBEN, 0), Vector2(sz.x, sz.z)))
		_theke_deckflaeche(p, sz)
		_theke_front(p, sz)

## Blick eines Theken-Möbels: nach den Wänden, aber immer so, dass seine Länge in der Reihe liegt.
func _theken_blick(r: Array, sz: Vector3) -> String:
	var blick := blick_name(moebel_front(cfg.target, r))
	if sz.x != sz.z and (sz.x > sz.z) != (blick in ["sued", "nord"]):
		return "sued" if sz.x > sz.z else "ost"
	return blick

## Vitrine: Körper auf der Bodenoberkante, dann Tisch mit Beute oder Korpus und Glasdeckel.
func _baue_vitrine(r: Array, feld: Rect2) -> void:
	var p := _mitte3(feld)
	var sz := _sz3(feld)
	# Körper auf der Bodenoberkante, wie das Vitrinenbild (_objekt_bild, Fuß BODEN_OBEN)
	_kollisionskasten(Vector3(sz.x, 1.0, sz.z), p + Vector3(0, BODEN_OBEN + 0.5, 0))
	# Beute mit eigenem Bild (Tisch) bleibt in der Vitrinen-Logik: Sicherung und Alarm wie gehabt, sichtbar ist das Bild
	if _baue_tisch_mit_beute(r):
		return
	_baue_vitrinenbild(r, feld)

## Tisch mit Beute: liefert false, wenn das Möbel keine Beute mit eigenem Bild trägt.
func _baue_tisch_mit_beute(r: Array) -> bool:
	var beute_auf := _bild_unter_beute(r)
	if beute_auf == "":
		return false
	var platte := _moebel_grund(r, 0.0, 0.0).get_center()
	var typ: String = cfg.target.bild_unter[beute_auf]
	var blick := blick_name(moebel_front(cfg.target, r))
	_moebel_sprite(typ, blick, platte)
	var bild: Texture2D = load(GameData.MOEBEL_BILD[typ][blick])
	_beute_auf_platte(beute_auf, platte, float(bild.get_height()) / GameData.MOEBEL_PX_PRO_M)
	return true

## Vitrinenbild in der Schrägansicht der Vorderseite. Der Glasdeckel liegt auf dem Korpus und verschwindet beim Öffnen (siehe _sync).
## Lange Vitrine: die Malzeile hat dieselben Koordinaten wie ein Rechteck in den Daten. Der Vergleich über `in`
## schlägt bei Zahlen fehl, weil Ganzzahl und Kommazahl dort nicht gleich gelten, deshalb Zahl für Zahl.
func _ist_lange_vitrine(r: Array) -> bool:
	for rect in cfg.target.get("vitrinen_lang", []):
		var gleich := true
		for i in 4:
			gleich = gleich and float(r[i]) == float(rect[i])
		if gleich:
			return true
	return false


func _baue_vitrinenbild(r: Array, feld: Rect2) -> void:
	# Die Vorderseite zeigt in den Raum, daher das Bild der Richtung, in die die Front schaut
	var richtung := blick_name(moebel_front(cfg.target, r))
	var deckel: Array = []
	var quer := richtung == "nord" or richtung == "sued"
	if _ist_lange_vitrine(r):
		deckel.append(_baue_vitrine_aus(GameData.VITRINE_LANG_MODELL, _mitte3(feld), quer))
	else:
		# Je Feld ein Modell
		for teil in _felder_je_bild(feld.position.x, feld.position.y, feld.end.x, feld.end.y):
			deckel.append(_baue_vitrine_aus(GameData.VITRINE_MODELL, teil, quer))
	_case_lids[_feld_anker(r)] = deckel


## Vitrine aus dem Modell: Körper und Sockel bleiben stehen, der zurückgegebene Glasdeckel wird beim Öffnen ausgeblendet.
## Die lange Seite des Modells liegt bei Nord und Süd entlang der Wand, bei Ost und West quer dazu.
func _baue_vitrine_aus(daten: Dictionary, p: Vector3, entlang_x: bool) -> Node:
	var halter := _modell_halter(p, entlang_x)
	halter.position.y = BODEN_OBEN
	var modell := _lade_modell(daten.pfad)
	_verglasen(modell)
	halter.add_child(modell)
	_modell_schatten(modell, halter.transform)
	return modell.find_child("Glasdeckel", true, false)


## Glasflächen des Vitrinenmodells werden halbtransparent gezeichnet. Das Modell trägt die Glasdarstellung
## als Erweiterung KHR_materials_transmission, die im Spiel als undurchsichtige Fläche ankommt.
func _verglasen(wurzel: Node) -> void:
	var glas := StandardMaterial3D.new()
	glas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glas.albedo_texture = _glanzstreifen()
	glas.roughness = 0.04
	glas.metallic_specular = 1.0  # deutlicher Glanz, damit die klare Scheibe als Glas erkennbar bleibt
	for mi in wurzel.find_children("*", "MeshInstance3D", true, false):
		var netz := (mi as MeshInstance3D).mesh
		for i in netz.get_surface_count():
			if netz.surface_get_material(i) != null and netz.surface_get_material(i).resource_name == "Glas":
				(mi as MeshInstance3D).set_surface_override_material(i, glas)

## Glasfarbe mit zwei schrägen, weichen Lichtstreifen wie auf der Vorlage. Anfang und Ende sind gleich, damit sie kachelt.
func _glanzstreifen() -> GradientTexture2D:
	var verlauf := Gradient.new()
	var klar := Color(0.8, 0.92, 1.0, 0.06)
	var hell := Color(0.95, 0.98, 1.0, 0.17)
	verlauf.offsets = PackedFloat32Array([0.0, 0.3, 0.38, 0.46, 0.56, 0.6, 0.64, 1.0])
	verlauf.colors = PackedColorArray([klar, klar, hell, klar, klar, hell, klar, klar])
	var bild := GradientTexture2D.new()
	bild.gradient = verlauf
	bild.fill_to = Vector2(0.5, 0.5)  # schräg, wiederholt sich über die Diagonale
	bild.repeat = GradientTexture2D.REPEAT
	return bild

## Tresor: Körper mit geschlossener Tür im Korpusbild, die offene Ansicht liegt am selben Standort und ist nur sichtbar, wenn er offen ist.
func _baue_tresor(r: Array, feld: Rect2) -> void:
	var p := _mitte3(feld)
	var sz := _sz3(feld)
	_kollisionskasten(Vector3(sz.x, 1.6, sz.z), p + Vector3(0, BODEN_OBEN + 0.8, 0), Color(0.5, 0.5, 0.56))
	# Das Korpusbild zeigt die geschlossene Tresortür schon. Eine zweite Tür darüber würde doppelt gezeichnet.
	var anc_s := _feld_anker(r)
	_safe_korpus[anc_s] = _objekt_bild(GameData.SAFE_KORPUS_BILD, p, sz.x)
	_safe_korpus[anc_s].set_meta("mit_schatten", true)
	var innen := _objekt_bild(GameData.SAFE_OFFEN_BILD, p, sz.x)
	innen.visible = false
	_safe_innen[anc_s] = innen

## Richtungen (Felder), in denen eine Wand an das Möbelstück grenzt. Außerhalb des Grundrisses zählt als Wand.
static func moebel_wand_seiten(target: Dictionary, r: Array) -> Array:
	var seiten := []
	var mx := int((int(r[0]) + int(r[2])) * 0.5)
	var my := int((int(r[1]) + int(r[3])) * 0.5)
	var sb := Sim.SUB
	var pruefe := {
		Vector2i(-1, 0): Vector2i(int(r[0]) - sb / 2, my),
		Vector2i(1, 0): Vector2i(int(r[2]) + sb / 2, my),
		Vector2i(0, -1): Vector2i(mx, int(r[1]) - sb / 2),
		Vector2i(0, 1): Vector2i(mx, int(r[3]) + sb / 2),
	}
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		if Sim.plan_tile(target, pruefe[d]) == "W":
			seiten.append(d)
	return seiten

## Raumseite eines Möbelstücks: der Gegenseite der ersten Wand. Ohne Wand zeigt es nach Süden, zur Kamera.
## Name der Blickrichtung zum Bildschlüssel (wie MOEBEL_BILD): Süden = +y, Norden = -y.
static func blick_name(front: Vector2i) -> String:
	if front.y != 0:
		return "sued" if front.y > 0 else "nord"
	return "ost" if front.x > 0 else "west"

static func moebel_front(target: Dictionary, r: Array) -> Vector2i:
	var seiten := moebel_wand_seiten(target, r)
	if seiten.is_empty():
		return Vector2i(0, 1)
	# Steht das Möbel an mehreren Wänden, zählt die Wand an seiner langen Seite: das Bild liegt dann flach an ihr
	var lang_x: bool = int(r[2]) - int(r[0]) >= int(r[3]) - int(r[1])
	for d in seiten:
		if (d.y != 0) == lang_x:
			return -d
	# Nur an den kurzen Seiten eine Wand: ein längliches Möbel zeigt mit der langen Seite nach Süden in den Raum,
	# ein quadratisches mit der Wand im Rücken (nach der Wand gerichtet)
	return Vector2i(0, 1) if int(r[2]) - int(r[0]) > int(r[3]) - int(r[1]) else -seiten[0]

## Grundfläche eines Möbelstücks, von "unten" bis "oben", mit eingerückten Wandseiten (ohne Zeichnung).
func _moebel_grund(r: Array, unten: float, oben: float) -> AABB:
	var sb := float(Sim.SUB)
	var x0 := float(r[0]) / sb
	var z0 := float(r[1]) / sb
	var x1 := float(r[2]) / sb
	var z1 := float(r[3]) / sb
	var inset := WAND_DICKE_3D * 0.5
	for d in moebel_wand_seiten(cfg.target, r):
		if d.x < 0: x0 += inset
		if d.x > 0: x1 -= inset
		if d.y < 0: z0 += inset
		if d.y > 0: z1 -= inset
	return AABB(Vector3(x0, unten, z0), Vector3(x1 - x0, oben - unten, z1 - z0))

## Höhe der Fläche, auf der die Kasse steht: ein Tisch an derselben Stelle, sonst die Theke.
## Die Tischplatte ist Teil des Möbelbildes; ihre Höhe folgt demselben Maß wie die Beute auf der Platte (_beute_auf_platte).
func _kasse_ablage(r: Array) -> float:
	for e in GameData.DEKO.get(str(cfg.target.get("id", "")), []):
		var t: Array = e.rect
		var ueberlappt := int(r[0]) < int(t[2]) and int(t[0]) < int(r[2]) and int(r[1]) < int(t[3]) and int(t[1]) < int(r[3])
		if e.kind == "tisch" and ueberlappt:
			var tex: Texture2D = load(GameData.MOEBEL_BILD[str(e.get("typ", "tisch"))]["sued"])
			return BODEN_OBEN + float(tex.get_height()) / GameData.MOEBEL_PX_PRO_M * GameData.MOEBEL_PLATTE_ANTEIL
	# Theke als Möbelbild: die Kasse steht auf der Höhe seiner Platte
	var theke := str(cfg.target.get("typ_fuer_code", {}).get("H", ""))
	if theke != "" and not GameData.MOEBEL_MODELL.has(theke):
		var bild: Texture2D = load(GameData.MOEBEL_BILD[theke]["sued"])
		return BODEN_OBEN + float(bild.get_height()) / GameData.MOEBEL_PX_PRO_M * GameData.MOEBEL_PLATTE_ANTEIL
	return GameData.OBJEKT_HOEHE.H

## Bild eines Möbelstücks (schräge Ansicht von oben): Breite = Länge entlang der Wand, Höhe folgt dem
## Seitenverhältnis des Bildes, damit nichts gestreckt wird. Die Raumseite zeigt in den Raum.
## Möbel als Bild in einer Blickrichtung (wie die Vitrine). Breite und Höhe folgen aus dem Bild und dem Maßstab MOEBEL_PX_PRO_M.
## Möbeltyp eines Grundrisscodes: je Gebäude überschreibbar ("typ_fuer_code"), sonst der allgemeine Typ.
func _typ_fuer_code(code: String) -> String:
	var eigene: Dictionary = cfg.target.get("typ_fuer_code", {})
	if eigene.has(code):
		return str(eigene[code])
	return GameData.MOEBEL_TYP_FUER_CODE[code]

## Möbel auf einem Streifen gleicher Zeichen. Ein Objekt aus der Liste steht einmal über seine ganze Grundfläche,
## seine übrigen Felder werden übersprungen. Felder ohne Objekt (Altbestand, je Feld ein Möbel) bekommen je ein Stück.
func _moebel_zeile(r: Array, code: String) -> void:
	var sb := Sim.SUB
	for fy in range(int(r[1]) / sb, int(r[3]) / sb):
		for fx in range(int(r[0]) / sb, int(r[2]) / sb):
			var feld := Vector2i(fx, fy)
			var objekt := GebaeudeMoebel.objekt_bei(cfg.target, feld)
			if objekt.is_empty():
				_moebel_darstellen(_typ_fuer_code(code), [fx * sb, fy * sb, (fx + 1) * sb, (fy + 1) * sb, code])
			elif GebaeudeMoebel.anker(objekt) == feld:
				var a := GebaeudeMoebel.anker(objekt)
				var b := a + Vector2i(int(objekt.breite), int(objekt.tiefe))
				_moebel_darstellen(_typ_fuer_code(code), [a.x * sb, a.y * sb, b.x * sb, b.y * sb, code], str(objekt.get("blick", "")))

## Ein Möbelstück: als 3D-Modell, wenn der Typ eines hat, sonst als Bild.
## Ohne Blickrichtung des Möbels (blick leer) folgt die Ansicht den Wänden.
func _moebel_darstellen(typ: String, r: Array, blick := "") -> void:
	var richtung := blick if blick != "" else blick_name(moebel_front(cfg.target, r))
	var hoehe := 0.0
	if GameData.MOEBEL_MODELL.has(typ):
		hoehe = _moebel_modell(typ, r, richtung)
	else:
		_moebel_sprite(typ, richtung, _moebel_grund(r, 0.0, 0.0).get_center())
		hoehe = float(load(GameData.MOEBEL_BILD[typ][richtung]).get_height()) / GameData.MOEBEL_PX_PRO_M
	# Beute, die flach auf diesem Möbel liegt, bekommt ihre Platte in dessen Höhe
	var lid := _bild_unter_beute(r)
	if lid != "":
		_beute_auf_platte(lid, _moebel_grund(r, 0.0, 0.0).get_center(), hoehe)

## 3D-Modell auf der Grundrissfläche: gleichmäßig so skaliert, dass es hineinpasst, zur Blickrichtung gedreht
## und auf dem Boden stehend. Die Maße kommen aus dem Modell selbst, damit Einheiten (m oder cm) keine Rolle spielen.
func _moebel_modell(typ: String, r: Array, blick: String) -> float:
	var eintrag: Dictionary = GameData.MOEBEL_MODELL[typ]
	var grund := _moebel_grund(r, 0.0, 0.0)
	var modell := _lade_modell(eintrag.pfad)
	add_child(modell)
	var box := _modell_box(modell)
	var dreh := _blick_winkel(blick) - _blick_winkel(eintrag.front)
	var dreh_basis := Basis(Vector3.UP, dreh)
	var gedreht := Transform3D(dreh_basis, Vector3.ZERO) * box
	var skala := minf(grund.size.x / gedreht.size.x, grund.size.z / gedreht.size.z)
	var basis := dreh_basis.scaled(Vector3.ONE * skala)
	if eintrag.get("strecken", false):
		# Reihenmöbel (Theke): nur die Länge (x des Modells) folgt der Reihe, Höhe und Tiefe bleiben
		basis = dreh_basis * Basis.from_scale(Vector3(maxf(grund.size.x, grund.size.z) / box.size.x, 1.0, 1.0))
	var gestellt := Transform3D(basis, Vector3.ZERO) * box
	var mitte := gestellt.get_center()
	modell.transform = Transform3D(basis, Vector3(grund.get_center().x - mitte.x, -gestellt.position.y, grund.get_center().z - mitte.z))
	_modell_schatten(modell, Transform3D.IDENTITY)
	return gestellt.size.y

## Schatten eines stehenden 3D-Modells aus seiner Standfläche. halter: Lage des Elternknotens.
func _modell_schatten(modell: Node3D, halter: Transform3D) -> void:
	var box := halter * modell.transform * _modell_box(modell)
	add_child(_schatten(Vector3(box.get_center().x, BODEN_OBEN, box.get_center().z), Vector2(box.size.x, box.size.z)))

## Drehwinkel um die Hochachse, der eine Blickrichtung (sued, nord, ost, west) auf die Modellvorderseite legt.
static func _blick_winkel(blick: String) -> float:
	var richtung: Vector2 = {"sued": Vector2(0, 1), "nord": Vector2(0, -1), "ost": Vector2(1, 0), "west": Vector2(-1, 0)}[blick]
	return atan2(richtung.x, richtung.y)

## Begrenzungskasten eines Modells in seinem eigenen Raum (alle Gitter zusammen).
func _modell_box(modell: Node3D) -> AABB:
	var box := AABB()
	var erster := true
	for m in modell.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var teil := _lage_relativ(mi, modell) * mi.get_aabb()
		box = teil if erster else box.merge(teil)
		erster = false
	return box

func _moebel_sprite(typ: String, blick: String, p: Vector3) -> void:
	var pfad: String = GameData.MOEBEL_BILD[typ][blick]
	var tex: Texture2D = load(pfad)
	_objekt_bild(pfad, p, float(tex.get_width()) / GameData.MOEBEL_PX_PRO_M).set_meta("mit_schatten", true)

## Schatten unter den Möbelbildern: ihr Stand hängt von Kamera und Stockwerk ab, darum erst nach den Etagen.
func _baue_bodenschatten() -> void:
	for sp in get_children().filter(func(n): return n.has_meta("mit_schatten")):
		_bodenschatten(sp)

## Viele Bilder haben durchsichtige Ränder und hängen darum im Raum über dem Boden. Der Schatten liegt dort, wo aus
## Sicht der Spielkamera dieses Stockwerks die sichtbare Unterkante auf den Boden fällt.
func _bodenschatten(sp: Sprite3D) -> void:
	var sichtbar := _deckendes_rechteck(sp.texture)
	var etage: int = _etagen_versatz.get(sp, 0)
	var kamera := _cam_home.origin
	if etage > 0:
		var reihen: Array = cfg.target.floors[etage].rows
		var mitte_z := (float(reihen[0]) + float(reihen[1])) * 0.5 - (float(reihen[0]) - float(cfg.target.floors[0].rows[0]))
		kamera = _cam_pose(Vector3(_cam_mid.x, etage * LEVEL_H, mitte_z), _cam_dist).origin
	var px := sp.pixel_size
	var quer := (float(sichtbar.get_center().x) - float(sp.texture.get_width()) * 0.5) * px
	var unter := (float(sichtbar.end.y) - float(sp.texture.get_height()) * 0.5) * px
	var kante := sp.position + _cam_home.basis.x * quer - _cam_home.basis.y * unter
	var boden := etage * LEVEL_H + BODEN_OBEN
	var strecke := (kamera.y - boden) / (kamera.y - kante.y)
	var breite := float(sichtbar.size.x) * px * strecke
	var tiefe := minf(float(sichtbar.size.x), float(sichtbar.size.y)) * px * strecke * GameData.SCHATTEN_BILD_TIEFE
	var fuss := kamera + (kante - kamera) * strecke
	var mi := _schatten(Vector3(fuss.x, etage * LEVEL_H + BODEN_OBEN, fuss.z - tiefe * 0.3), Vector2(breite, tiefe))
	add_child(mi)
	_static_floor[mi] = _static_floor.get(sp, -1)
	if etage > 0:
		_etagen_versatz[mi] = etage

## Rechteck der deckenden Bildpunkte. Image.get_used_rect zählt auch fast unsichtbare Reste mit, das verschöbe den Schatten.
func _deckendes_rechteck(textur: Texture2D) -> Rect2i:
	var bild := textur.get_image().duplicate() as Image
	if bild.is_compressed():
		bild.decompress()
	bild.convert(Image.FORMAT_RGBA8)
	var daten := bild.get_data()
	var breite := bild.get_width()
	var von := Vector2i(breite, bild.get_height())
	var bis := Vector2i.ZERO
	for i in range(3, daten.size(), 4):
		if daten[i] > 127:
			var punkt := Vector2i((i / 4) % breite, (i / 4) / breite)
			von = von.min(punkt)
			bis = bis.max(punkt + Vector2i.ONE)
	return Rect2i(von, bis - von)

## Id der Beute, die auf dieser Fläche liegt und ein eigenes Möbelbild hat (Zieldaten "bild_unter"); leer, wenn keine.
func _bild_unter_beute(r: Array) -> String:
	# Beute auf einer Platte: jedes Feld des Möbels zählt, nicht nur das Eck
	var sb := float(Sim.SUB)
	var bilder: Dictionary = cfg.target.get("bild_unter", {})
	for l in cfg.target.loot:
		var lage := Vector2i(int(l.pos[0]), int(l.pos[1]))
		var im_moebel := lage.x >= floori(float(r[0]) / sb) and lage.x < ceili(float(r[2]) / sb)
		im_moebel = im_moebel and lage.y >= floori(float(r[1]) / sb) and lage.y < ceili(float(r[3]) / sb)
		if im_moebel and bilder.has(l.id):
			return l.id
	return ""

## Beute, die flach auf der Möbelplatte liegt: ein Blatt mit zwei Rollen an den Schmalseiten. Das Blatt ist Kind
## der Platte-Position; Anzeige blendet es aus, sobald die Beute entwendet ist (state != ROOM).
func _beute_auf_platte(lid: String, p: Vector3, bild_hoehe: float) -> void:
	var hoehe := BODEN_OBEN + bild_hoehe * GameData.MOEBEL_PLATTE_ANTEIL + 0.005
	var modell := str(GameData.ITEMS[lid].get("modell", ""))
	if modell != "":
		var m := _modell_auf_platte(modell, Vector3(p.x, hoehe, p.z))
		_in_etage_heben(m)
		_auf_platte[lid] = m
		return
	var vor_bild := Vector3(0, 0, GameData.FLACHE_BEUTE_VOR_BILD)
	var blatt := _box_m(Vector3(0.22, 0.01, 0.3), Vector3(p.x, hoehe, p.z) + vor_bild, _mat(GameData.FLACHE_BEUTE_FARBE, 0.8), false)
	for dz in [-0.14, 0.14]:
		var rolle := MeshInstance3D.new()
		var zylinder := CylinderMesh.new()
		zylinder.top_radius = 0.025
		zylinder.bottom_radius = 0.025
		zylinder.height = 0.22
		rolle.mesh = zylinder
		rolle.material_override = _mat(GameData.FLACHE_BEUTE_FARBE, 0.6)
		rolle.rotation = Vector3(0, 0, PI * 0.5)
		rolle.position = Vector3(0, 0.02, dz)
		blatt.add_child(rolle)
	_in_etage_heben(blatt)
	_auf_platte[lid] = blatt

## Beute-Modell auf der Platte: Fuß auf der Platte, Mitte über dem Punkt, größte Kante BEUTE_MODELL_GROESSE.
func _modell_auf_platte(pfad: String, fuss: Vector3) -> Node3D:
	var m := _lade_modell(pfad)
	add_child(m)
	var box := _modell_box(m)
	var kante := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var f := GameData.BEUTE_MODELL_GROESSE / maxf(kante, 0.001)
	m.scale = Vector3.ONE * f
	var mitte := box.get_center()
	m.position = Vector3(fuss.x - mitte.x * f, fuss.y - box.position.y * f, fuss.z - mitte.z * f)
	return m

## Unsichtbarer Kollisionskörper der Vitrine: ohne Umriss und ohne Zeichnung (layers 0). Die Sichtbarkeit
## wird jeden Frame gesetzt, deshalb steuert hier die Ebene und nicht das Flag "visible".
func _kollisionskasten(size: Vector3, pos: Vector3, col := Color(0.93, 0.9, 0.86)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, 0.25)
	mi.position = pos
	mi.layers = 0
	add_child(mi)
	return mi

## Standard-Fuß: die Oberkante der Bodenplatte (0,1 m), sonst steht das Bild im Boden.

## Objekt als aufrecht stehendes Bild (wie das Fahrzeug): Breite in Metern, Fuß auf der Höhe fuss.
## Einrichtungsbild mit echter Höhe in Metern. Die Breite folgt aus dem Bild, damit nichts gestreckt wird.
## Lampen je Eintrag der Zieldaten "lichter": warmes Licht ohne Schattenwurf (siehe SCHATTEN_VERSATZ). Jede Lampe gehört zu ihrer Etage,
## sonst leuchtete das ausgeblendete Obergeschoss ins Erdgeschoss.
func _build_lichter(liste: Array) -> void:
	for l in liste:
		var lampe := OmniLight3D.new()
		lampe.light_color = Color(1.0, 0.78, 0.48)
		lampe.light_energy = float(l.energie)
		lampe.omni_range = float(l.reichweite)
		lampe.omni_attenuation = 1.1
		lampe.shadow_enabled = false
		lampe.position = Vector3(float(l.feld[0]) + 0.5, float(l.hoehe), float(l.feld[1]) + 0.5)
		_static_floor[lampe] = _floor_idx_z(lampe.position.z) if cfg.target.has("floors") else -1
		_in_etage_heben(lampe)
		add_child(lampe)

## Versatz eines Bildes: höchstens ein Achtel Feld in beide Richtungen, fest aus der Lage berechnet.
## Die Logik bleibt unverändert, nur die Darstellung wirkt lebendiger (Raumregeln, Abschnitt 6).
static func versatz(r: Array) -> Vector2:
	var s := sin(float(r[0]) * 12.9898 + float(r[1]) * 78.233) * 43758.5453
	var t := sin(float(r[1]) * 39.346 + float(r[0]) * 11.135) * 24634.6345
	return Vector2((s - floorf(s)) * 0.25 - 0.125, (t - floorf(t)) * 0.25 - 0.125)

func _objekt_hoch(pfad: String, p: Vector3, hoehe: float, fuss := BODEN_OBEN) -> Sprite3D:
	var tex: Texture2D = load(pfad)
	return _objekt_bild(pfad, p, hoehe * float(tex.get_width()) / float(tex.get_height()), fuss)

## Vitrinen und Tresore sind ein Feld breit. Ein Rechteck aus mehreren Feldern bekommt je Feld ein eigenes Bild,
## sonst würde das Bild so breit wie das ganze Rechteck und entsprechend hoch.
func _felder_je_bild(x0: float, y0: float, x1: float, y1: float) -> Array:
	var mitten := []
	for fy in range(int(round(y0)), int(round(y1))):
		for fx in range(int(round(x0)), int(round(x1))):
			mitten.append(Vector3(fx + 0.5, 0, fy + 0.5))
	return mitten

## Frontseite der Theke am Südende, also der Seite, die von der Kamera gesehen wird: ein Schubladenfeld, aufrecht, Unterkante am Boden.
func _theke_front(p: Vector3, sz: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(sz.x, GameData.OBJEKT_HOEHE.H)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = _bild_mat(GameData.THEKE_FRONT_BILD)
	mi.position = Vector3(p.x, GameData.OBJEKT_HOEHE.H * 0.5, p.z + sz.z * 0.5 + 0.01)
	add_child(mi)

## Deckfläche der Theke: liegt flach auf der Oberkante, das Bild zeigt nach Norden oben.
func _theke_deckflaeche(p: Vector3, sz: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(sz.x, sz.z)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = _bild_mat(GameData.THEKE_BILD)
	mi.rotation_degrees.x = -90.0
	mi.position = Vector3(p.x, GameData.OBJEKT_HOEHE.H + 0.005, p.z)
	add_child(mi)

func _objekt_bild(pfad: String, p: Vector3, breite: float, fuss := BODEN_OBEN) -> Sprite3D:
	var bild: Texture2D = load(pfad)
	var sp := Sprite3D.new()
	sp.texture = bild
	sp.pixel_size = breite / float(bild.get_width())
	sp.position = Vector3(p.x, fuss + float(bild.get_height()) * sp.pixel_size * 0.5, p.z)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED   # volle Ausrichtung zur Kamera: die Kamera schaut von oben, senkrechte Bilder wären sonst gestaucht
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD   # transparente Bildteile werden verworfen, nicht schwarz gezeichnet
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sp)
	return sp

## Halter für ein Bauteil in der Wand: Ursprung auf dem Feld, bei senkrechter Wand um 90 Grad gedreht.
func _modell_halter(p: Vector3, entlang_x: bool) -> Node3D:
	var halter := Node3D.new()
	halter.position = p
	halter.rotation.y = 0.0 if entlang_x else -PI * 0.5
	add_child(halter)
	return halter

## Ohne Besitzer: Teile, die später umgehängt werden (Türblatt, Fensterflügel), dürfen keinen Besitzer aus dem Modell tragen.
func _lade_modell(pfad: String) -> Node3D:
	var modell := (load(pfad) as PackedScene).instantiate() as Node3D
	_besitzer_loesen(modell)
	return modell


func _besitzer_loesen(knoten: Node) -> void:
	for kind in knoten.get_children():
		kind.set_owner(null)
		_besitzer_loesen(kind)

## Fensterflügel aus dem Modell, auf die Öffnung gestreckt: Feldbreite entlang der Wand, Brüstung bis Sturz.
## Das Glas ist ein eigener Knoten, damit beim Aufbrechen nur die Scheiben verschwinden und der Rahmen bleibt.
func _fenster_modell(p: Vector3, entlang_x: bool, fsz: Vector3) -> Node3D:
	var halter := _modell_halter(p, entlang_x)
	var laenge := fsz.x if entlang_x else fsz.z
	var hoehe := GameData.FENSTER_STURZHOEHE - GameData.FENSTER_BRUSTHOEHE
	var modell := _lade_modell(GameData.FENSTER_MODELL.pfad)
	modell.position = Vector3(0.0, GameData.FENSTER_BRUSTHOEHE, 0.0)
	modell.scale = Vector3(laenge / GameData.FENSTER_MODELL.breite, hoehe / GameData.FENSTER_MODELL.hoehe, 1.0)
	halter.add_child(modell)
	# Der Glasknoten sitzt in Fenstermitte: dort entstehen die Splitter. Erst setzen, dann die Scheiben umhängen,
	# sonst würden sie mit dem Knoten wandern.
	# Feste Farben statt der Modelltexturen: die Grab3D-Texturen liegen auf den Flächen nicht sauber.
	for rahmen in modell.find_children("*", "MeshInstance3D", true, false):
		rahmen.material_override = _mat(GameData.FENSTER_RAHMEN_FARBE, 0.6)
	var glas := Node3D.new()
	glas.position = Vector3(0.0, (GameData.FENSTER_BRUSTHOEHE + GameData.FENSTER_STURZHOEHE) * 0.5, 0.0)
	halter.add_child(glas)
	var glas_mat := StandardMaterial3D.new()
	glas_mat.albedo_color = GameData.FENSTER_GLAS_FARBE
	glas_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glas_mat.roughness = 0.02
	glas_mat.metallic_specular = 0.8
	for scheibe: Node in modell.find_children("*_glass", "MeshInstance3D", true, false):
		_umhaengen(scheibe, glas, halter)
		scheibe.material_override = glas_mat
	# Fensterrahmen und Glas bleiben ohne Röntgen-Shader: der Rahmen behält seinen Holzton, das Glas bleibt klar.
	return glas

## Hängt einen Knoten um, ohne ihn zu verschieben. Die Lage wird relativ zum Halter übernommen: Beim Bau hängt der
## Halter noch nicht im Baum, globale Transformationen sind dort nicht gültig.
func _umhaengen(knoten: Node3D, neuer_vater: Node3D, halter: Node3D) -> void:
	var rel := _lage_relativ(knoten, halter)
	knoten.reparent(neuer_vater, false)
	knoten.transform = neuer_vater.transform.affine_inverse() * rel


## Transformation des Knotens relativ zum Vorfahren, über die Kette der lokalen Transformationen.
func _lage_relativ(knoten: Node3D, vorfahr: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node3D = knoten
	while n != vorfahr:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t

## Tür: Zarge und Blatt aus dem Modell. Die Zarge steht fest und reicht bis zur Sturzunterkante.
## Das Blatt wird an seiner Angelkante in ein Scharnier gehängt, das beim Öffnen schwingt.
func _tuer_scharnier(p: Vector3, entlang_x: bool, eintrag: Dictionary) -> Node3D:
	var halter := _modell_halter(p, entlang_x)
	var sturz_unten := 0.1 + DOOR_H + 0.09
	var modell := _lade_modell(GameData.TUER_MODELL.pfad)
	modell.scale = Vector3(1.0, sturz_unten / GameData.TUER_MODELL.hoehe, 1.0)
	halter.add_child(modell)
	var blatt := modell.find_child("door_leaf", true, false) as MeshInstance3D
	var scharnier := Node3D.new()
	scharnier.position = Vector3(blatt.position.x + blatt.get_aabb().position.x, 0.0, 0.0)
	halter.add_child(scharnier)
	_umhaengen(blatt, scharnier, halter)
	blatt.material_override = _mat(GameData.TUER_BLATT_FARBE, 0.6)
	modell.find_child("door_body", true, false).material_override = _mat(GameData.TUER_RAHMEN_FARBE, 0.6)
	if str(eintrag.get("stil", "innen")) == "haus":
		_haustuer_ausstatten(halter, scharnier, blatt, sturz_unten)
	# Die Metalltür wird nach dem Haus-Stil gesetzt, sonst überdeckt ihr das Holz
	if str(eintrag.get("kind", "holz")) == "stahl":
		blatt.material_override = _textur_mat("stahl_tuer", GameData.STAHLTUER_TOENUNG)
	return scharnier

## Der Türeintrag der Daten zu diesem Feld. Stil und Material stehen darin, leer wenn es keinen gibt.
func _tuer_eintrag(anc: Vector2i) -> Dictionary:
	for d in cfg.target.get("doors", []):
		if Vector2i(int(d.pos[0]), int(d.pos[1])) == anc:
			return d
	return {}

## Haustür: dunkles Blatt mit Eisenbändern (am Blatt, schwingen mit) und Steinpfosten neben der Öffnung.
func _haustuer_ausstatten(halter: Node3D, scharnier: Node3D, blatt: MeshInstance3D, sturz_unten: float) -> void:
	blatt.material_override = _textur_mat("ambient_holz_tuer", GameData.HAUSTUER_HOLZ_TOENUNG)
	# Maße des Blatts im Scharnier-Koordinatensystem, damit die Bänder auf dem Blatt liegen
	var box: AABB = blatt.get_aabb()
	var mitte: Vector3 = blatt.position + box.get_center()
	var band_mat := _mat(GameData.HAUSTUER_BAND_FARBE, 0.5)
	for anteil in GameData.HAUSTUER_BAENDER:
		var hoehe_band: float = box.position.y + box.size.y * anteil
		_kasten_an(scharnier, Vector3(box.size.x * 0.9, 0.06, box.size.z + 0.02), Vector3(mitte.x, blatt.position.y + hoehe_band, mitte.z), band_mat)
	var stein_mat := _mat(GameData.HAUSTUER_STEIN_FARBE, 0.9)
	var pfosten := GameData.HAUSTUER_PFOSTEN_BREITE
	for seite in [-1.0, 1.0]:
		_kasten_an(halter, Vector3(pfosten, sturz_unten, WAND_DICKE_3D + 0.06), Vector3(seite * (0.5 + pfosten * 0.5), sturz_unten * 0.5, 0.0), stein_mat)

func _kasten_an(eltern: Node3D, groesse: Vector3, pos: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = groesse
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	eltern.add_child(mi)

## Übrige Wände bekommen den Röntgen-Kreis: Wände zwischen Kamera und Figur werden in der Nähe der Figur durchlässig (siehe _sync_roentgen).
func _zu_roentgen(teile: Array) -> void:
	for mi in teile:
		var alt: StandardMaterial3D = mi.get_active_material(0)
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/roentgen_kreis.gdshader")
		m.set_shader_parameter("tex", alt.albedo_texture)
		# Teile ohne Textur behalten ihre Farbe, etwa der Holzrahmen eines Fensters
		m.set_shader_parameter("tint", alt.albedo_color if alt.albedo_texture == null else Color.WHITE)
		mi.material_override = m
		_roentgen_mats.append(m)

## Teile einer Vorderwand (zur Straße) bekommen das Ausschnitt-Material, das Figuren verdeckt und im Gebäude ausblendet.
func _zu_vorderwand(teile: Array) -> void:
	for mi in teile:
		var alt: StandardMaterial3D = mi.get_active_material(0)
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/vordere_wand.gdshader")
		m.set_shader_parameter("tex", alt.albedo_texture)
		mi.material_override = m
		_vordere_mats.append(m)

## Wände als volle Blöcke: je Wandfeld ein Körper über die ganze Feldbreite. Ecken und Wandenden stoßen so
## von selbst zusammen, Tür und Fenster sind Aussparungen. Die Aufteilung kommt aus GameData.wand_bloecke.
func _build_walls(spec: Dictionary) -> void:
	var aussen_g := _aussen_gitter(spec)
	_aussen_g = aussen_g
	_aussen_spec = spec
	var zellen := _wand_zellen(GameData.wand_bloecke(spec.paint))
	# Die Südkante jeder Etage ist deren Vorderseite zur Straße: dort gilt die Transparenzregel
	_vorn_je_etage = {}
	for z in zellen:
		var fi := _floor_idx_z(float(z.y))
		_vorn_je_etage[fi] = maxf(float(_vorn_je_etage.get(fi, 0.0)), float(z.y) + 1.0)
	for arm in _wand_arme(zellen):
		var r: Array = arm.r
		var waagerecht: bool = arm.h
		var w: float = r[2] - r[0]
		var d: float = r[3] - r[1]
		var c := Vector2((r[0] + r[2]) * 0.5, (r[1] + r[3]) * 0.5)
		var aus := _aussen_h(aussen_g, spec, [r[0], r[2]], c.y) if waagerecht else _aussen_v(aussen_g, spec, [r[1], r[3]], c.x)
		var an_vorn: bool = _ist_vorderwand_arm(r, waagerecht)
		var teile := _wand_stueck(Vector3(w, WALL_H, d), Vector3(c.x, WALL_H * 0.5, c.y), 2 if waagerecht else 0, aus, an_vorn)
		# Wandkrone in Ziegel: von oben und aus dem Schrägwinkel ist die Wand als Wand erkennbar
		var krone := _box_m(Vector3(w, 0.08, d), Vector3(c.x, WALL_H + 0.04, c.y), _wand_mat(GameData.oberflaeche(cfg.target, "aussen")), false)
		if an_vorn:
			# Vorderwand samt Krone: die obere Fläche ist von oben sichtbar und muss mit ausblenden
			_zu_vorderwand(teile)
			_zu_vorderwand([krone])
		else:
			_zu_roentgen(teile + [krone])

## Ein Wandarm hat das Vorderwand-Material, wenn er an der Vorderkante seiner Etage liegt. Eine waagerechte Wand liegt dort;
## eine senkrechte Wand trägt es als Eckstück, wenn sie an der Vorderkante endet.
func _ist_vorderwand_arm(r: Array, waagerecht: bool) -> bool:
	if waagerecht:
		return _ist_vorderwand_zeile(floori((r[1] + r[3]) * 0.5))
	return _ist_vorderwand_zeile(floori(r[3] - 0.01))

## Wandzellen aus den Wandblöcken: je Feld ein Eintrag.
func _wand_zellen(blocke: Array) -> Array:
	var zellen := []
	for b in blocke:
		for x in range(int(b[0]), int(b[2])):
			for y in range(int(b[1]), int(b[3])):
				var z := Vector2i(x, y)
				if not zellen.has(z):
					zellen.append(z)
	return zellen

## Wand als dünne Arme (0,5 m, auf der Feldlinie zentriert). Jede Zelle zieht einen Arm zu jedem Nachbarn
## bis zur Feldkante. Ein freies Ende bekommt einen Arm bis zur Kante, eine Einzelzelle einen kleinen Pfosten.
## So schließen sich Ecken und Anschlüsse, und die Wand läuft ohne Lücke durch.
func _wand_arme(zellen: Array) -> Array:
	var h := WAND_DICKE_3D * 0.5
	var arme := []
	for z in zellen:
		var cx := float(z.x) + 0.5
		var cy := float(z.y) + 0.5
		var nachbarn := {}
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			nachbarn[dir] = zellen.has(z + dir)
		var anzahl := 0
		for dir in nachbarn:
			if nachbarn[dir]:
				anzahl += 1
		if anzahl == 0:
			# Einzelner Pfeiler zwischen Öffnungen: über das ganze Feld, sonst bleibt neben ihm Luft
			arme.append({"r": [float(z.x), cy - h, float(z.x) + 1.0, cy + h], "h": true})
			continue
		var richtungen := []
		for dir in nachbarn:
			if nachbarn[dir]:
				richtungen.append(dir)
		if anzahl == 1:
			# Freies Ende: der Arm zur Gegenseite reicht bis zur Feldkante
			richtungen.append(-richtungen[0])
		# Ecke oder Anschluss: wo ein Arm quer dazu liegt, reicht er um die halbe Dicke über die Mitte,
		# damit das Eckquadrat geschlossen ist
		var quer_x: bool = nachbarn[Vector2i(1, 0)] or nachbarn[Vector2i(-1, 0)]
		var quer_y: bool = nachbarn[Vector2i(0, 1)] or nachbarn[Vector2i(0, -1)]
		for dir in richtungen:
			if dir == Vector2i(1, 0):
				arme.append({"r": [cx - (h if quer_y else 0.0), cy - h, cx + 0.5, cy + h], "h": true})
			elif dir == Vector2i(-1, 0):
				arme.append({"r": [cx - 0.5, cy - h, cx + (h if quer_y else 0.0), cy + h], "h": true})
			elif dir == Vector2i(0, 1):
				arme.append({"r": [cx - h, cy - (h if quer_x else 0.0), cx + h, cy + 0.5], "h": false})
			else:
				arme.append({"r": [cx - h, cy - 0.5, cx + h, cy + (h if quer_x else 0.0)], "h": false})
	return arme

## Erdgeschoss: die Treppe steigt von der Bodenoberkante bis zur Decke des Erdgeschosses (WALL_H) in Richtung des Obergeschosses.
## Jede Stufe ist ein Block bis zu ihrer Trittkante, so bleibt die Treppe massiv und trägt sich selbst. Zwei Geländer folgen der Steigung.
## Läufermaterial der Stufen: das Teppichmuster mit den Goldbändern, ein Stufenabstand zwischen zwei Messingstangen.
func _treppen_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(GameData.TREPPE_LAEUFER)
	m.albedo_color = GameData.TREPPE_LAEUFER_TOENUNG
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## Sie steigt immer von Süden nach Norden: andersherum sähe die Spielkamera unter die Schräge.
## Die Treppe ist eine Schräge. Die Stufen und ihre Tiefe kommen aus dem Läuferbild: Es zeigt Trittflächen mit
## Schatten, wie die Vorlage von oben. Das Bild wiederholt sich alle TREPPE_BILD_STUFEN Stufen entlang der Treppe.
func _treppe_steigend(p: Vector3, breite: float, laenge: float, stufen_vorgabe: int = 0) -> void:
	var hoehe := WALL_H - BODEN_OBEN
	# Stufenzahl aus den Daten, sonst aus der Höhe und dem festen Stufenmaß
	var stufen := stufen_vorgabe if stufen_vorgabe > 0 else roundi(hoehe / GameData.TREPPE_STUFENHOEHE)
	var t := laenge / stufen
	var unten := p.z + laenge * 0.5
	var oben := p.z - laenge * 0.5
	var links := p.x - breite * 0.5
	var rechts := p.x + breite * 0.5
	var bildlaenge := GameData.TREPPE_BILD_STUFEN * t
	var v_oben := laenge / bildlaenge
	var laeufer := SurfaceTool.new()
	laeufer.begin(Mesh.PRIMITIVE_TRIANGLES)
	laeufer.set_material(_treppen_material())
	_viereck(laeufer, [Vector3(links, BODEN_OBEN, unten), Vector3(rechts, BODEN_OBEN, unten), Vector3(rechts, WALL_H, oben), Vector3(links, WALL_H, oben)], [Vector2(0, 0), Vector2(1, 0), Vector2(1, v_oben), Vector2(0, v_oben)], Vector3(0, laenge, hoehe).normalized())
	# Beide Seiten sind Holzwände an der Innenkante, die knapp über die Schräge ragen. Von oben wären
	# senkrechte Flächen unter der Schräge sonst nicht zu sehen.
	var holz := SurfaceTool.new()
	holz.begin(Mesh.PRIMITIVE_TRIANGLES)
	holz.set_material(_textur_mat("ambient_holz_treppe", GameData.TREPPE_HOLZ_TOENUNG))
	var ueber := GameData.TREPPE_VERKLEIDUNG_UEBER
	for x in [links, rechts]:
		var zur_treppe := Vector3.LEFT if x > p.x else Vector3.RIGHT
		var ecken := [Vector3(x, BODEN_OBEN, unten), Vector3(x, BODEN_OBEN, oben), Vector3(x, WALL_H, oben), Vector3(x, BODEN_OBEN + ueber, unten)]
		_viereck(holz, ecken, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], zur_treppe)
	var mesh := ArrayMesh.new()
	laeufer.commit(mesh)
	holz.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	# Geländer über die ganze Treppe, bis zum oberen Ende der Schräge.
	var gelaender_laenge := Vector2(laenge, hoehe).length()
	var neigung := atan2(hoehe, laenge)
	for seite in [-1.0, 1.0]:
		var rail := _box_m(Vector3(0.05, 0.05, gelaender_laenge), Vector3(p.x + seite * (breite * 0.5 - 0.04), BODEN_OBEN + GameData.TREPPE_GELAENDER_HOEHE + hoehe * 0.5, p.z), _mat(GameData.TREPPE_GELAENDER_FARBE, 0.35, 0.6), false)
		rail.rotation.x = neigung

## Ein Viereck als zwei Dreiecke. Die Treppe wird ohne Rückseitenauslese gezeichnet, deshalb ist die Reihenfolge der Ecken egal.
func _viereck(st: SurfaceTool, ecken: Array, uvs: Array, normale: Vector3) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(normale)
		st.set_uv(uvs[i])
		st.add_vertex(ecken[i])

## Obergeschoss: der Abgang ist eine Öffnung im Boden. Er trägt denselben Läufer wie die Treppe im Erdgeschoss,
## ein Stück Läufer über die ganze Länge der Öffnung, damit beide Treppen gleich aussehen.
func _treppe_abgang(p: Vector3, breite: float, laenge: float) -> void:
	var stufen := roundi(laenge / GameData.TREPPE_TRITTTIEFE)
	var bildlaenge := GameData.TREPPE_BILD_STUFEN * laenge / float(stufen)
	var v_ende := laenge / bildlaenge
	# Der Knoten sitzt auf der Mitte der Öffnung, damit er wie die übrigen Teile seiner Etage zugeordnet und angehoben wird.
	var links := -breite * 0.5
	var rechts := breite * 0.5
	var unten := -laenge * 0.5
	var oben := laenge * 0.5
	var y := BODEN_OBEN + 0.01
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_treppen_material())
	_viereck(st, [Vector3(links, y, unten), Vector3(rechts, y, unten), Vector3(rechts, y, oben), Vector3(links, y, oben)], [Vector2(0, 0), Vector2(1, 0), Vector2(1, v_ende), Vector2(0, v_ende)], Vector3.UP)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(p.x, 0.0, p.z)
	add_child(mi)

## Etagen: nur die gewählte Etage zeigen. Die Zuordnung kommt aus der Höhe (Zeile der Karte).
func _floor_idx_z(z: float) -> int:
	var fl: Array = cfg.target.get("floors", [])
	for i in range(fl.size()):
		if z >= float(fl[i].rows[0]) and z < float(fl[i].rows[1]):
			return i
	return 0

## Liegt die Wandzeile y an der Südkante ihrer Etage (Vorderseite zur Straße)?
func _ist_vorderwand_zeile(y: int) -> bool:
	var fi := _floor_idx_z(float(y))
	return absf(float(y) + 1.0 - float(_vorn_je_etage.get(fi, -1.0))) < 0.01

func _is_ground(n: MeshInstance3D) -> bool:
	## Große Flächen (Boden, Straße) bleiben immer sichtbar.
	var sz: Vector3 = n.get_aabb().size
	return sz.x > 30.0 or sz.z > 30.0

func _lift_for_floor(i: int) -> Vector3:
	## Versatz einer Etage. Der Grundriss der oberen Etage liegt immer auf dem der ersten. Gestapelt steht sie
	## darüber (Höhe), in der Ansicht "Alle" daneben (seitlich).
	var fl: Array = cfg.target.get("floors", [])
	if i <= 0 or i >= fl.size():
		return Vector3.ZERO
	var zeile := -(float(fl[i].rows[0]) - float(fl[0].rows[0]))
	if _alle_ansicht:
		return Vector3(float(i) * _etagen_breite(), 0.0, zeile)
	return Vector3(0.0, float(i) * LEVEL_H, zeile)

## Breite einer Etage plus Abstand, in Metern (1 Feld = 1 m).
func _etagen_breite() -> float:
	return (_bx1 - _bx0) + ETAGEN_ABSTAND

## Hebt einen Knoten auf seine Etage und merkt sie sich, damit die Ansicht "Alle" ihn verschieben kann.
func _in_etage_heben(n: Node3D) -> void:
	var fi := _floor_idx_z(n.position.z)
	n.position = _L(n.position)
	if fi > 0:
		_etagen_versatz[n] = fi

## Ansicht "Alle": EG und OG liegen nebeneinander. Figuren, Beute und Wachen folgen über _L, feste Teile werden verschoben.
func _etagen_ansicht(alle: bool) -> void:
	if alle == _alle_ansicht or cfg.target.get("floors", []).size() < 2:
		return
	for n in _etagen_versatz:
		(n as Node3D).position -= _lift_for_floor(_etagen_versatz[n])
	_alle_ansicht = alle
	for n in _etagen_versatz:
		(n as Node3D).position += _lift_for_floor(_etagen_versatz[n])
	var breite := _bx1 - _bx0
	if alle:
		var mitte := Vector3(_cam_mid.x + _etagen_breite() * 0.5, 0.0, _cam_mid.y)
		_cam_home = _cam_pose(mitte, _cam_dist * (breite + _etagen_breite()) / breite)
	else:
		_cam_home = _cam_pose(Vector3(_cam_mid.x, 0.0, _cam_mid.y), _cam_dist)

## Position mit Etagenversatz (für Figuren, Beute, Wachen und Sichtlinien). Die Zuordnung kommt aus der Karte.
func _L(v: Vector3) -> Vector3:
	return v + _lift_for_floor(_floor_idx_z(v.z))

## Bodenkachel des Gebäudes als Material; die Helligkeit (tone) bleibt pro Feld erhalten.
## Freie Flächen im Erdgeschoss ab der Zeile "vorplatz_ab" (Vorplatz vor dem Gebäude) bekommen den Belag "vorplatz",
## alles andere den Innenboden. Obergeschosse sind Innenräume: dort gilt der Innenboden auch für freie Felder,
## sonst entstehen helle Flächen rund um die Möbel.
func _belag_fuer_feld(r: Array, tone: float) -> StandardMaterial3D:
	var ab := int(cfg.target.get("vorplatz_ab", 1 << 30))
	if String(r[4]) == "." and int(r[1]) >= ab and _floor_idx_z(float(r[1]) / Sim.SUB) == 0:
		return _belag_mat("vorplatz", tone)
	return _boden_mat(float(cfg.target.get("boden_helligkeit", tone)))

## Gehwege außerhalb des Grundrisses (Felder x0, y0, x1, y1) bekommen den Vorplatz-Belag. Sie liegen über dem Außenraum, deshalb leicht höher als die Bodenplatten.
func _build_gehwege(rechtecke: Array) -> void:
	for g in rechtecke:
		var x0 := float(g[0])
		var y0 := float(g[1])
		var x1 := float(g[2])
		var y1 := float(g[3])
		var p := Vector3((x0 + x1) * 0.5, 0, (y0 + y1) * 0.5)
		_box_m(Vector3(x1 - x0, 0.1, y1 - y0), p + Vector3(0, 0.06, 0), _belag_mat("vorplatz", 0.97), false)

## Holz mit Holzkachel aus ambientCG (CC0). Triplanar: die Maserung läuft ohne Naht über Blatt und Stufen.
func _textur_mat(art: String, tonung: Color) -> StandardMaterial3D:
	var key := "textur_%s_%s" % [art, tonung.to_html()]
	if _wand_cache.has(key):
		return _wand_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _kachel_bild(art)
	m.albedo_color = tonung
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wand_cache[key] = m
	return m

func _boden_mat(tone: float) -> StandardMaterial3D:
	return _belag_mat("boden", tone)

func _belag_mat(art: String, tone: float) -> StandardMaterial3D:
	var bodenart := GameData.oberflaeche(cfg.target, "boden")
	var belag := GameData.oberflaeche(cfg.target, art, bodenart)
	var key := "belag_%s_%.2f" % [belag, tone]
	if _wand_cache.has(key):
		return _wand_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _kachel_bild(belag)
	# Nachtlicht ist kühl und entsättigt beiges Material. Der Ton wird deshalb leicht warm gehalten, damit der Boden beige wirkt.
	m.albedo_color = Color(tone, tone * 0.96, tone * 0.84)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	# Mipmaps mit Anisotropie: die dünnen Fugen bleiben beim Verkleinern durchgehend sichtbar
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.9
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_wand_cache[key] = m
	return m
