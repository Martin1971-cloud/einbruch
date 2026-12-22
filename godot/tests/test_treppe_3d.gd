extends SceneTree
## Treppe im 3D-Grundriss als Geometrie. Das Erdgeschoss steigt von der Bodenoberkante bis zur Wandhöhe (WALL_H)
## in echten Stufen, je Stufe eine Trittfläche und eine Setzstufe. Der Abgang im Obergeschoss liegt auf dem Boden der Öffnung.
## Aufruf: godot --headless --path . --script res://tests/test_treppe_3d.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


## Das Netz der Treppe liefert Höhe, Länge und die Lage der obersten Stufe.
func _treppen_netz(welt: Node) -> MeshInstance3D:
	for ch in welt.get_children():
		if ch is MeshInstance3D and ch.mesh is ArrayMesh:
			return ch
	return null


## Eckpunkte des Läufers (Oberfläche 0). Die Holzwände ragen darüber hinaus und zählen nicht zur Schräge.
func _eckpunkte(mi: MeshInstance3D) -> PackedVector3Array:
	return mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func _init() -> void:
	var z_mitte := 6.0
	var laenge := 5.0
	var breite := 1.0
	_pruefe_eg(z_mitte, laenge, breite)
	_pruefe_eg_nordwaerts(z_mitte, breite, laenge)
	_pruefe_og_abgang(z_mitte, breite, laenge)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Erdgeschoss südwärts: Läufer und Geländer.
func _pruefe_eg(z_mitte: float, laenge: float, breite: float) -> void:
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	welt._treppe_steigend(Vector3(3.5, 0, z_mitte), breite, laenge, false)
	var mi := _treppen_netz(welt)
	_check(mi != null, "EG: die Treppe als ein Netz")
	if mi != null:
		_pruefe_laeufer(welt, mi, z_mitte, laenge)
	_pruefe_gelaender(welt)
	welt.free()


## Läuferform: Höhe, Länge, Wiederholung des Bildes, Richtung und Textur.
func _pruefe_laeufer(welt: Node, mi: MeshInstance3D, z_mitte: float, laenge: float) -> void:
	var punkte := _eckpunkte(mi)
	var hoch := -INF
	var tief := INF
	var vorn := INF
	var hinten := -INF
	for v in punkte:
		hoch = maxf(hoch, v.y)
		tief = minf(tief, v.y)
		vorn = minf(vorn, v.z)
		hinten = maxf(hinten, v.z)
	_check(absf(hoch - welt.WALL_H) < 0.001, "EG: die höchste Stufe liegt auf Wandhöhe")
	_check(absf(tief - welt.BODEN_OBEN) < 0.001, "EG: die unterste Stufe beginnt auf der Bodenoberkante")
	_check(absf(vorn - (z_mitte - laenge * 0.5)) < 0.001 and absf(hinten - (z_mitte + laenge * 0.5)) < 0.001, "EG: die Stufen füllen die Länge der Treppe")
	var wiederholungen := 0.0
	for uv in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		wiederholungen = maxf(wiederholungen, uv.y)
	var stufen := float(roundi((welt.WALL_H - welt.BODEN_OBEN) / GameData.TREPPE_STUFENHOEHE))
	_check(absf(wiederholungen - stufen / GameData.TREPPE_BILD_STUFEN) < 0.001, "EG: das Läuferbild wiederholt sich alle zwei Stufen")
	var oben_z := 0.0
	for v in punkte:
		if absf(v.y - welt.WALL_H) < 0.001:
			oben_z = v.z
	_check(oben_z > z_mitte, "EG südwärts: die oberste Stufe liegt zum höheren z hin")
	var laeufer_mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
	_check(laeufer_mat != null and laeufer_mat.albedo_texture != null, "EG: der Läufer trägt die Holztextur")


## Zwei Geländer, eines auf jeder Seite, bis zum oberen Ende der Treppe.
func _pruefe_gelaender(welt: Node) -> void:
	var gelaender := 0
	var geländer_oben := -INF
	for ch in welt.get_children():
		if ch is MeshInstance3D and ch.mesh is BoxMesh:
			gelaender += 1
			var halb: float = ch.mesh.size.z * 0.5
			geländer_oben = maxf(geländer_oben, ch.position.y + halb * absf(sin(ch.rotation.x)) + ch.mesh.size.y * 0.5)
	_check(gelaender == 2, "EG: zwei Geländer, eines auf jeder Seite")
	_check(absf(geländer_oben - (welt.WALL_H + GameData.TREPPE_GELAENDER_HOEHE)) < 0.05, "EG: die Geländer reichen bis zum oberen Ende der Treppe")


## Nordwärts: die obere Kante liegt am niedrigeren z-Ende, zum Abgang hin.
func _pruefe_eg_nordwaerts(z_mitte: float, breite: float, laenge: float) -> void:
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	welt._treppe_steigend(Vector3(3.5, 0, z_mitte), breite, laenge, true)
	var oben_z_nord := 0.0
	var mi_nord := _treppen_netz(welt)
	if mi_nord != null:
		for v in _eckpunkte(mi_nord):
			if absf(v.y - welt.WALL_H) < 0.001:
				oben_z_nord = v.z
	_check(oben_z_nord < z_mitte, "EG nordwärts: die oberste Stufe liegt zum Abgang hin (niedrigeres z)")
	welt.free()


## Obergeschoss: der Abgang ist ein Netz und füllt die Länge der Öffnung.
func _pruefe_og_abgang(z_mitte: float, breite: float, laenge: float) -> void:
	var abgang = load("res://scripts/screens/execution_welt.gd").new()
	abgang._treppe_abgang(Vector3(3.5, 0, z_mitte), breite, laenge)
	var netze := 0
	var laenge_ab := 0.0
	for ch in abgang.get_children():
		if ch is MeshInstance3D and ch.mesh is ArrayMesh:
			netze += 1
			for v in ch.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				laenge_ab = maxf(laenge_ab, absf(v.z))
	_check(netze == 1, "OG: der Abgang ist ein Netz mit dem Läufer der Treppe")
	_check(absf(laenge_ab * 2.0 - laenge) < 0.001, "OG: der Läufer füllt die Länge der Öffnung")
	abgang.free()
