extends SceneTree
## Prüft in der 3D-Ausführung, dass sich Einrichtung, Beute und Vitrinen nicht durchdringen.
## Wände, Böden, Türen, Treppen und Fenster zählen nicht; nur freistehende Körper (Möbel, Vitrinen, Beute).
## Dazu: Einrichtung schwebt nicht (steht auf dem Boden, auf einem Körper oder hängt an einer Wand),
## und die Türzargen reichen bis zum Boden.
## Aufruf: godot --headless --path . --script res://tests/test_ueberlappung_3d.gd
var _main: Node
var _frames := 0
var _fails := 0
var _ziele := ["kiosk", "kuriositaet"]
var _index := 0
var _ex: Node = null

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

## Alle Kastenkörper unter dem Knoten.
func _kasten(knoten: Node, liste: Array) -> void:
	for ch in knoten.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is BoxMesh:
			liste.append(ch)
		_kasten(ch, liste)

## Körper, die als Einrichtung zählen: nicht Boden, nicht Wand, nicht Tür, nicht Umriss.
func _freistehend(m: MeshInstance3D) -> bool:
	var s := (m.mesh as BoxMesh).size
	if s.y < 0.3:
		return false   # Böden, Schwellen, Podeste
	if s.y >= 2.0:
		return false   # Wände und Türen
	if m.material_override is StandardMaterial3D:
		var mat := m.material_override as StandardMaterial3D
		if mat.albedo_color.is_equal_approx(Color(0.04, 0.05, 0.08)):
			return false   # Umrisse (dunkle Hülle)
		if mat.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.25)):
			return false   # Beute: steckt im Möbel (Vitrine, Safe) und ist im Grundriss ausgeblendet
		if mat.albedo_color.is_equal_approx(Color(0.7, 0.55, 0.2)):
			return false   # Gemälde: hängen absichtlich im Rahmen an der Wand
		if mat.albedo_texture != null:
			return false   # Türblätter und Scheiben mit Bild: liegen auf dem Körper
	return true

## Beute und Umrisse zählen nicht als Stütze: sie stecken in Möbeln oder liegen über dem Körper.
func _beute_oder_umriss(m: MeshInstance3D) -> bool:
	if m.material_override is StandardMaterial3D:
		var c := (m.material_override as StandardMaterial3D).albedo_color
		return c.is_equal_approx(Color(1.0, 0.82, 0.25)) or c.is_equal_approx(Color(0.04, 0.05, 0.08))
	return false

## a steht auf b: Unterkante von a liegt auf der Oberkante von b, die Grundflächen überlappen.
func _auf(a: AABB, b: AABB) -> bool:
	return absf(b.end.y - a.position.y) < 0.02 and a.position.x < b.end.x and b.position.x < a.end.x and a.position.z < b.end.z and b.position.z < a.end.z

## a hängt an b: eine Seitenfläche von a liegt auf einer Seitenfläche der Wand b.
func _an_wand(a: AABB, b: AABB) -> bool:
	var tol := 0.05
	var y_ok := a.position.y < b.end.y and b.position.y < a.end.y
	var z_ok := a.position.z < b.end.z and b.position.z < a.end.z
	var x_ok := a.position.x < b.end.x and b.position.x < a.end.x
	if y_ok and z_ok and (absf(a.end.x - b.position.x) < tol or absf(b.end.x - a.position.x) < tol):
		return true
	return y_ok and x_ok and (absf(a.end.z - b.position.z) < tol or absf(b.end.z - a.position.z) < tol)

## Wandmaterial: Textur-Material oder Shader-Material (Röntgen-Wände, Vorderwand).
func _hat_wandmaterial(mi: MeshInstance3D) -> bool:
	if mi.material_override is ShaderMaterial:
		return true
	return mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).albedo_texture != null

## Steht ein Körper: auf dem Boden, auf einem anderen Körper oder an einer Wand.
func _steht(a: AABB, stuetzen: Array, waende: Array) -> bool:
	if a.position.y < 0.02:
		return true
	for b in stuetzen:
		if _auf(a, b):
			return true
	for b in waende:
		if _an_wand(a, b):
			return true
	return false

## Berührung an der Kante zählt nicht: Überlappung nur, wenn sie mehr als eine Toleranz beträgt.
## Kein grow() mit negativem Wert, weil das bei dünnen Körpern eine negative Größe ergibt.
func _ueberlappt(a: AABB, b: AABB) -> bool:
	var tol := Vector3.ONE * 0.02
	var lo := a.position.max(b.position) + tol
	var hi := a.end.min(b.end) - tol
	return lo.x < hi.x and lo.y < hi.y and lo.z < hi.z

## Standfeld einer Einrichtung aus der DEKO-Liste: Stühle und Pflanzen sind Bilder ohne Körper, sie zählen mit ihrem Feld.
func _deko_feld(e: Dictionary) -> AABB:
	var r: Array = e.rect
	var x0 := float(r[0]) / Sim.SUB
	var y0 := float(r[1]) / Sim.SUB
	var x1 := float(r[2]) / Sim.SUB
	var y1 := float(r[3]) / Sim.SUB
	return AABB(Vector3(x0, 0.0, y0), Vector3(x1 - x0, GameData.OBJEKT_HOEHE[String(e.kind)], y1 - y0))

func _aabb(m: MeshInstance3D) -> AABB:
	return m.global_transform * (m.mesh as BoxMesh).get_aabb()

## Die obere Etage liegt in 3D um die Zeilen ihres Grundrisses nach vorn verschoben (siehe _lift_for_floor).
## Ein Grundrissfeld der Zeile z steht dort bei z minus diesem Versatz.
func _zeilen_versatz(ziel: Dictionary, zeile: float) -> float:
	var fl: Array = ziel.get("floors", [])
	for f in fl:
		if zeile >= float(f.rows[0]) and zeile < float(f.rows[1]):
			return float(f.rows[0]) - float(fl[0].rows[0])
	return 0.0

func _process(_d: float) -> bool:
	_frames += 1
	if _ex == null:
		return _starte_naechstes()
	if _frames < 4:
		return false
	_pruefe_ziel()
	_index += 1
	_ex = null
	_main.queue_free()
	_main = null
	return false

## Startet die Ausführung des nächsten Ziels. true, wenn alle Ziele geprüft sind.
func _starte_naechstes() -> bool:
	if _frames % 4 != 1:
		return false
	if _index >= _ziele.size():
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
		return true
	var G = root.get_node("/root/Game")
	G.reset()
	var z: String = _ziele[_index]
	var cfg := {"target": GameData.TARGETS[z], "team": [], "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false}
	G.ausfuehrung_cfg = cfg
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_main.go("execution", {"config": cfg})
	_ex = _main.current
	_frames = 0
	return false

## Alle Prüfungen für das aktuelle Ziel. Die Reihenfolge bestimmt die Ausgabe.
func _pruefe_ziel() -> void:
	var ziel: String = _ziele[_index]
	var kasten: Array = []
	_kasten(_ex, kasten)
	var teile: Array = []
	for m in kasten:
		if _freistehend(m):
			teile.append(m)
	var waende := _pruefe_waende(ziel, kasten)
	_pruefe_wandtreffer(ziel, teile, waende)
	_pruefe_wandluecken(ziel, kasten)
	_pruefe_deko(ziel, teile, waende)
	_pruefe_ueberschneidung(ziel, teile)
	_pruefe_schweben(ziel, kasten, teile)
	_pruefe_zargen(ziel, kasten)

## Wände: hohe Körper mit Wandmaterial. Jede braucht einen Wand-Shader, sonst bliebe sie im Gebäude undurchsichtig.
func _pruefe_waende(ziel: String, kasten: Array) -> Array:
	var waende: Array = []
	for m in kasten:
		var mi := m as MeshInstance3D
		var ws := (mi.mesh as BoxMesh).size
		if ws.y >= 2.0 and ws.y <= 2.7 and _hat_wandmaterial(mi):
			waende.append(mi)
	_check(waende.size() > 0, "%s: Wände gefunden (%d), Prüfung ist nicht leer" % [ziel, waende.size()])
	# Jede Wand trägt einen Wand-Shader: Röntgen-Kreis oder (zur Straße) die Vorderwand.
	var ohne_shader := 0
	for w in waende:
		var sm := (w as MeshInstance3D).material_override as ShaderMaterial
		if sm == null or (not sm.shader.resource_path.ends_with("roentgen_kreis.gdshader") and not sm.shader.resource_path.ends_with("vordere_wand.gdshader")):
			ohne_shader += 1
	_check(ohne_shader == 0, "%s: jede Wand hat den Wand-Shader (%d ohne)" % [ziel, ohne_shader])
	return waende

## Keine Einrichtung steckt in einer Wand.
func _pruefe_wandtreffer(ziel: String, teile: Array, waende: Array) -> void:
	var wandtreffer := 0
	for m in teile:
		for w in waende:
			if _ueberlappt(_aabb(m), _aabb(w)):
				wandtreffer += 1
				if wandtreffer <= 5:
					print("  Wand-Durchdringung %s: %s %s in Wand %s" % [ziel, str(m.global_position), str((m.mesh as BoxMesh).size), str(w.global_position)])
	_check(wandtreffer == 0, "%s: keine Einrichtung steckt in einer Wand (%d Fälle)" % [ziel, wandtreffer])

## Wände laufen aufeinander: jede Wandzelle und jede Kante zwischen zwei Wandzellen liegt in einer Wand.
func _pruefe_wandluecken(ziel: String, kasten: Array) -> void:
	var fein := Sim.create(GameData.TARGETS[ziel], [], {}, GameData.car_now("limo", 85.0))
	var zw := ceili(float(fein.fine_w) / Sim.SUB)
	var zh := ceili(float(fein.fine_h) / Sim.SUB)
	# Wandstücke: hohe Körper mit Wandmaterial. Die Vorderwand hat ein eigenes Shader-Material, auch sie zählt.
	var wand_boxen: Array = []
	for m in kasten:
		var wm := m as MeshInstance3D
		var hoch := (wm.mesh as BoxMesh).size.y >= 2.0 and (wm.mesh as BoxMesh).size.y <= 2.7
		if hoch and _hat_wandmaterial(wm):
			wand_boxen.append(_aabb(wm))
	var luecken := 0
	var wandzellen := 0
	for y in range(zh):
		for x in range(zw):
			if fein.ftile(Vector2i(x, y) * Sim.SUB + Vector2i(8, 8)) != "W":
				continue
			wandzellen += 1
			luecken += _zelle_luecken(fein, Vector2i(x, y), zw, zh, wand_boxen, GameData.TARGETS[ziel], ziel)
	_check(luecken == 0, "%s: Wände laufen ohne Lücke durch (%d Lücken an %d Wandzellen)" % [ziel, luecken, wandzellen])

## Lücken an einer Wandzelle: Mitte, Eckquadrate und Kanten zu Nachbarwänden müssen gedeckt sein. Gibt die Zahl der Lücken zurück.
func _zelle_luecken(fein, zelle: Vector2i, zw: int, zh: int, wand_boxen: Array, ziel_daten: Dictionary, ziel: String) -> int:
	var x := zelle.x
	var y := zelle.y
	var luecken := 0
	var punkte := [Vector2(x + 0.5, y + 0.5)]
	# Eckzellen (Nachbarn waagerecht und senkrecht): alle vier Eckquadrate müssen geschlossen sein
	var waagerecht_n: bool = (x + 1 < zw and fein.ftile(Vector2i(x + 1, y) * Sim.SUB + Vector2i(8, 8)) == "W") or (x > 0 and fein.ftile(Vector2i(x - 1, y) * Sim.SUB + Vector2i(8, 8)) == "W")
	var senkrecht_n: bool = (y + 1 < zh and fein.ftile(Vector2i(x, y + 1) * Sim.SUB + Vector2i(8, 8)) == "W") or (y > 0 and fein.ftile(Vector2i(x, y - 1) * Sim.SUB + Vector2i(8, 8)) == "W")
	if waagerecht_n and senkrecht_n:
		for dx in [-0.2, 0.2]:
			for dy in [-0.2, 0.2]:
				punkte.append(Vector2(x + 0.5 + dx, y + 0.5 + dy))
	if x + 1 < zw and fein.ftile(Vector2i(x + 1, y) * Sim.SUB + Vector2i(8, 8)) == "W":
		punkte.append(Vector2(x + 1.0, y + 0.5))
	if y + 1 < zh and fein.ftile(Vector2i(x, y + 1) * Sim.SUB + Vector2i(8, 8)) == "W":
		punkte.append(Vector2(x + 0.5, y + 1.0))
	var pz_versatz := _zeilen_versatz(ziel_daten, float(y))
	for pk in punkte:
		var gedeckt := false
		for a in wand_boxen:
			if pk.x > a.position.x - 0.02 and pk.x < a.end.x + 0.02 and pk.y - pz_versatz > a.position.z - 0.02 and pk.y - pz_versatz < a.end.z + 0.02:
				gedeckt = true
				break
		if not gedeckt:
			luecken += 1
			if luecken <= 8:
				print("  Wandlücke %s: Zelle %s bei %s" % [ziel, str(Vector2i(x, y)), str(pk)])
	return luecken

## DEKO-Stühle und -Pflanzen: ihr Standfeld darf kein Möbel und keine Wand berühren.
func _pruefe_deko(ziel: String, teile: Array, waende: Array) -> void:
	var deko_felder: Array = []
	for e in GameData.DEKO.get(ziel, []):
		if String(e.kind) == "stuhl" or String(e.kind) == "pflanze":
			deko_felder.append(_deko_feld(e))
	var deko_treffer := 0
	for d in deko_felder:
		for m in teile:
			if _ueberlappt(d, _aabb(m)):
				deko_treffer += 1
		for w in waende:
			if _ueberlappt(d, _aabb(w)):
				deko_treffer += 1
	_check(deko_treffer == 0, "%s: Stühle und Pflanzen stecken in keinem Möbel und keiner Wand (%d Fälle)" % [ziel, deko_treffer])

## Keine Einrichtung durchdringt eine andere.
func _pruefe_ueberschneidung(ziel: String, teile: Array) -> void:
	var treffer := 0
	for i in range(teile.size()):
		for j in range(i + 1, teile.size()):
			if _ueberlappt(_aabb(teile[i]), _aabb(teile[j])):
				treffer += 1
				if treffer <= 5:
					print("  Überschneidung %s: %s %s %s und %s %s %s" % [ziel, str(teile[i].global_position), str((teile[i].mesh as BoxMesh).size), str(teile[i].material_override.albedo_color if teile[i].material_override is StandardMaterial3D else "-"), str(teile[j].global_position), str((teile[j].mesh as BoxMesh).size), str(teile[j].material_override.albedo_color if teile[j].material_override is StandardMaterial3D else "-")])
	_check(treffer == 0, "%s: keine Einrichtung durchdringt eine andere (%d Paare)" % [ziel, treffer])

## Schweben: Stützen sind alle festen Körper (auch dünne Sockel), Wände sind die hohen Körper.
func _pruefe_schweben(ziel: String, kasten: Array, teile: Array) -> void:
	var stuetzen: Array = []
	var waende_k: Array = []
	for m in kasten:
		var mi := m as MeshInstance3D
		if _beute_oder_umriss(mi):
			continue
		if (mi.mesh as BoxMesh).size.y >= 2.0:
			waende_k.append(_aabb(mi))
		else:
			stuetzen.append(_aabb(mi))
	# Über Türen und Fenstern liegt der Sturz; er ist Teil der Wand und hängt nicht
	var oeffnungen: Array = []
	for d in GameData.TARGETS[ziel].get("doors", []):
		oeffnungen.append(Vector2(float(d.pos[0]) + 0.5, float(d.pos[1]) + 0.5))
	var schwebend: Array = []
	for m in teile:
		var a := _aabb(m)
		if _steht(a, stuetzen, waende_k):
			continue
		var mitte := Vector2(a.get_center().x, a.get_center().z)
		var ueber_oeffnung := false
		for o in oeffnungen:
			if mitte.distance_to(o) < 1.0:
				ueber_oeffnung = true
		if not ueber_oeffnung:
			schwebend.append(m)
	for m in schwebend.slice(0, 3):
		print("  schwebt %s: Unterkante %.2f, Größe %s, bei %s" % [ziel, _aabb(m).position.y, str((m.mesh as BoxMesh).size), str(m.global_position)])
	_check(schwebend.is_empty(), "%s: keine Einrichtung schwebt (%d Teile)" % [ziel, schwebend.size()])

## Türzargen: dunkle Rahmen um die Öffnung reichen bis zum Boden.
func _pruefe_zargen(ziel: String, kasten: Array) -> void:
	var zargen := 0
	var zargen_hoch := 0
	for m in kasten:
		var mi := m as MeshInstance3D
		if mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).albedo_color.is_equal_approx(Color(0.12, 0.1, 0.09)) and (mi.mesh as BoxMesh).size.y > 1.5:
			zargen += 1
			if _aabb(mi).position.y > 0.02:
				zargen_hoch += 1
	_check(zargen_hoch == 0, "%s: Türzargen stehen auf dem Boden (%d Zargen, %d hängen)" % [ziel, zargen, zargen_hoch])
