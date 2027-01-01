class_name ExecGrund
extends Node3D
## Ausführung, Grundbausteine: Materialien, Quader, Lampen, Wandmaterial, Figuren-Vorlagen.

var main: Node

var args: Dictionary = {}

var sim: Sim

var cfg: Dictionary

var speed: float = GameData.AUSFUEHRUNG_TEMPO

var paused := false

var finished := false

var _acc := 0.0
## Ort von Crew und Wachen vor dem letzten Simulationsschritt, für die Bilder dazwischen.
var _vorher := {}

var _door_nodes := {}

var _case_lids := {}          # Vitrinen-Deckel (Zelle -> Liste der Glasdeckel als 3D-Knoten), verschwinden beim Öffnen

var _panel_led: MeshInstance3D = null  # Lampe am Alarmpanel

var _panel_on := false

var _floor_pick := "folgen"   # gezeigte Etage (id), "alle" oder "folgen" (Etage der laufenden Person)
var _gewaehlt := ""          # per Klick gewählte Person (id), leer = keine

var _follow_floor := 0        # zuletzt gefolgte Etage (Index)

var _cam: Camera3D

var _cam_home: Transform3D
var _alle_ansicht := false          # Ansicht "Alle": die Etagen liegen nebeneinander statt übereinander
var _etagen_versatz := {}           # Knoten -> Etage, die beim Umschalten der Ansicht mit verschoben werden
var _cam_dist := 20.0   # Abstand der Kamera vom Blickziel (perspektivisch)

## Kamera: perspektivisch, 55 Grad Neigung von oben, die Linien verjüngen sich zur Ferne.
const CAM_NEIGUNG := 55.0
const CAM_FOV := 30.0

## Kameraposition für einen Blick auf "ziel" aus dem Abstand "d", mit der festen Neigung.
func _cam_pose(ziel: Vector3, d: float) -> Transform3D:
	var r := deg_to_rad(CAM_NEIGUNG)
	var pos := ziel + Vector3(0.0, sin(r), cos(r)) * d
	return Transform3D(Basis.looking_at(ziel - pos, Vector3.UP), pos)

## Abstand, bei dem die Höhe "sichtbar" ins Bild passt (perspektivisch: sichtbare Höhe = 2 d tan(FOV/2)).
func _cam_abstand(sichtbar: float) -> float:
	return sichtbar * 0.5 / tan(deg_to_rad(CAM_FOV) * 0.5)

var _static_floor := {}        # feste Teile des Gebäudes -> Etage (-1 = außen, immer sichtbar)

var _cam_mid := Vector2.ZERO

var _bx0 := 0.0                # Gebäude-Breite in Feldern (außerhalb: immer sichtbar)

var _bx1 := 0.0

var _paint_nodes := {}        # Gemälde an der Wand (Beute-Id -> Knoten)

var _panel_flap: Node3D = null  # Klappe am Alarmpanel (Steuerkasten): öffnet sich bei Überbrückung

var _spots: Array = []        # Scheinwerfer: leuchten bei Alarm

var _siren: MeshInstance3D = null  # Sirene: dreht sich und blinkt bei Alarm

var _teil_offen := {}     # Offene Tresortür oder Kassenschublade (Zelle -> Knoten), sichtbar, sobald offen
var _teil_zu := {}        # Geschlossene Tresortür oder Kassenschublade (Zelle -> Knoten)
var _vordere_mats := []   # Materialien der Vorderwand (zur Straße): werden im Gebäude gerastert durchlässig
var _roentgen_mats := []  # Materialien der übrigen Wände: Röntgen-Kreis um die erste Figur
var _rand_cache := {}     # Randumriss je Figurenbild (Schlüssel: Bild-ID)
var _innenraeume := []    # Bodenflächen des Gebäudes in Feldern [x0, y0, x1, y1]
var _ausblend := 0.0      # wie stark die Vorderwand gerade durchlässig ist (gleitet zum Ziel)
var _vorn_je_etage := {}  # Etage -> Südkante ihrer Vorderwand (Vorderseite zur Straße), in Feldern
var _aussen_g := PackedByteArray()   # Außenerkennung des Grundrisses (1 = außen), für Wandteile an Türen und Fenstern
var _aussen_spec := {}               # feiner Grundriss, zu dem _aussen_g gehört

var _window_nodes := {}   # Glasscheiben der Schaufenster (Zelle -> Knoten)
var _auf_platte := {}     # Beute-Id -> flaches Blatt auf einer Möbelplatte; sichtbar, solange die Beute im Raum liegt

var _broken := {}         # bereits zerbrochene Scheiben

var _shards: Array = []   # fallende Glassplitter {node, vel}

var _crew_nodes := {}

var _guard_nodes := {}

var _loot_nodes := {}

var _car_node: Node3D

var _cone_nodes := {}

var _ring_nodes := {}

var _sight_nodes := {}

var _cone_t := 0.0

var _layer: CanvasLayer

const STATE_COL3D := {
	"PATROL": Color(0.35, 0.85, 0.55),
	"RESPOND": Color(0.45, 0.72, 1.0),
	"ALERT": Color(0.98, 0.85, 0.3),
	"INVESTIGATE": Color(1.0, 0.6, 0.25),
	"ALARMED": Color(1.0, 0.28, 0.28),
}

var _status: Label

var _clock: Label

var _log: RichTextLabel
var _protokoll: PanelContainer  # zugeklappt, bis nach dem Beginn die erste Meldung kommt
var _funk_gemeldet := false     # danach bestimmt allein der Spieler, ob es offen ist
const PROTOKOLL_GROESSE := Vector2(560, 72)  # drei Zeilen, der Schauplatz hat Vorrang

var _result_btn: Button

var _pause_btn: Button

const WALL_H := 2.6   # 1 Feld = 1 m: Wandhöhe ca. 2,6 m
const WAND_DICKE_3D := 0.5   # Darstellung: eine Feldwand wird 0,5 m dick gezeichnet, auf der Feldlinie zentriert. Im Grundriss bleibt sie 1 Feld.
const DOOR_H := 2.08  # Türhöhe: Standardmaß einer Innentür (2,08 m)

const LEVEL_H := 3.2  # Höhe einer Etage (Wand plus Decke)
const ETAGEN_ABSTAND := 2.0  # Abstand in Feldern zwischen den Etagen in der Ansicht "Alle"

const TRESOR_BEUTE_VORN := 0.2     # Beutebild im Tresor: so weit aus der Mitte nach vorn (Anteil der Tiefe)
const TRESOR_BEUTE_HOEHE := 0.27   # und auf dieser Höhe (Anteil der Tresorhöhe), im unteren Fach
const TRESOR_BEUTE_GROESSE := 0.65  # verkleinert, damit das Bild in das Fach passt
const WAND_FUGE := 0.02   # Abstand eines Wandmöbels zur Wandfläche, damit sich die Flächen nicht berühren
const BLICK_RICHTUNG := {"sued": Vector2i(0, 1), "nord": Vector2i(0, -1), "ost": Vector2i(1, 0), "west": Vector2i(-1, 0)}
const WALL_T := 0.25  # sichtbare Wandstärke in 3D (die Kollision bleibt beim Originalmaß)

const CREW_COL := {"mira": Color(0.4, 0.8, 1.0), "ilja": Color(0.6, 1.0, 0.5), "teo": Color(1.0, 0.7, 0.3), "rosa": Color(1.0, 0.5, 0.8)}

# ---------------------------------------------------------------- Welt
var _mat_cache := {}
var _ring_cache := {}  # Verdachtsring je Segmentzahl: nur 48 Stufen, nicht bei jedem Schritt neu bauen

func _mat(col: Color, rough := 0.85, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f" % [col.to_html(), rough, metal, emit]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	# Cel-Shading: klare Lichtstufen statt weicher Verläufe, ohne Glanzlichter
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit
	_mat_cache[key] = m
	return m

var _outline_mat: StandardMaterial3D = null

## Dunkler Umriss für den Cel-Look: eine etwas größere Hülle, deren Vorderseiten nicht gezeichnet werden.
func _outline(parent: Node3D, mesh: Mesh, grow: float, pos: Vector3, size: Vector3) -> void:
	if _outline_mat == null:
		_outline_mat = StandardMaterial3D.new()
		_outline_mat.albedo_color = Color(0.04, 0.05, 0.08)
		_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _outline_mat
	mi.scale = Vector3((size.x + grow) / maxf(size.x, 0.001), (size.y + grow) / maxf(size.y, 0.001), (size.z + grow) / maxf(size.z, 0.001))
	mi.position = pos
	parent.add_child(mi)

## Material mit Bild (Türblatt, Fenster, Tresortür): das Bild liegt auf allen Flächen, Ränder sind ausgestanzt.
## Ausschnitt [x0, y0, x1, y1] in Bruchteilen des Bildes: nur dieser Teil wird auf den Körper gelegt (ohne Türrahmen).
func _bild_mat(pfad: String, ausschnitt := [0.0, 0.0, 1.0, 1.0]) -> StandardMaterial3D:
	var key := "bild|%s|%s" % [pfad, str(ausschnitt)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(pfad)
	m.roughness = 0.7
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.uv1_scale = Vector3(ausschnitt[2] - ausschnitt[0], ausschnitt[3] - ausschnitt[1], 1.0)
	m.uv1_offset = Vector3(ausschnitt[0], ausschnitt[1], 0.0)
	_mat_cache[key] = m
	return m

## Körper mit Gebäudematerial. Ohne Umriss, wenn er als Teil einer Säulenreihe (Treppe) sonst als schwarzer Block erscheint.
func _box_m(size: Vector3, pos: Vector3, mat: Material, umriss := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	if umriss:
		_outline(self, bm, 0.1, pos, size)
	return mi

var _wand_cache := {}

## Kachelbild für Wand oder Boden: "stein" und "ziegel" bleiben die Standardbilder, andere Namen sind Dateien in assets/tiles.
func _kachel_bild(art: String) -> Texture2D:
	if art == "ziegel":
		return _ziegel_bild()
	if art == "stein":
		return _stein_bild()
	var path := "res://assets/tiles/%s.png" % art
	return load(path) if ResourceLoader.exists(path) else _stein_bild()

## Wandmaterial mit prozeduraler Textur. Triplanar: die Muster laufen ohne Kanten über alle Flächen.
func _wand_mat(art: String) -> StandardMaterial3D:
	if _wand_cache.has(art):
		return _wand_cache[art]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _kachel_bild(art)
	m.albedo_color = Color(1, 1, 1)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	m.roughness = 0.92
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_wand_cache[art] = m
	return m

## Ziegelmauer: Reihen mit Versatz, dunkler Mörtel, leicht unterschiedliche Steine.
func _ziegel_bild() -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var reihe := 16
	var breite := 32
	for y in range(n):
		var r := int(y / reihe)
		var versatz := (breite / 2) if r % 2 == 1 else 0
		var fy := y % reihe
		for x in range(n):
			var xx := (x + versatz) % n
			var fx := xx % breite
			var mortel := fy == 0 or fx == 0
			var basis := Color(0.58, 0.28, 0.2)
			if mortel:
				img.set_pixel(x, y, Color(0.68, 0.65, 0.6))
			else:
				var ton := 0.9 + rng.randf() * 0.2 if (r * 7 + int(xx / breite)) % 5 != 0 else 0.8
				img.set_pixel(x, y, Color(basis.r * ton, basis.g * ton, basis.b * ton))
	return ImageTexture.create_from_image(img)

## Bruchsteinmauer: unregelmäßige Blöcke mit dunklen Fugen.
func _stein_bild() -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var y := 0
	while y < n:
		var h := 18 + rng.randi() % 10
		var x := 0
		while x < n:
			var w := 26 + rng.randi() % 24
			var g := 0.42 + rng.randf() * 0.12
			for yy in range(y, mini(y + h, n)):
				for xx in range(x, mini(x + w, n)):
					var fuge := yy == y or xx == x
					if fuge:
						img.set_pixel(xx, yy, Color(0.22, 0.21, 0.2))
					else:
						img.set_pixel(xx, yy, Color(g, g * 0.97, g * 0.92))
			x += w
		y += h
	return ImageTexture.create_from_image(img)

func _box(size: Vector3, pos: Vector3, col: Color, rough := 0.85, metal := 0.0, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, rough, metal, emit)
	mi.position = pos
	add_child(mi)
	# Flache Bodenplatten ohne Umriss, sonst entsteht ein Liniengitter auf dem Boden
	if size.y > 0.3:
		_outline(self, bm, 0.1, pos, size)
	return mi

func _cyl(radius: float, height: float, pos: Vector3, col: Color, rough := 0.5, metal := 0.0, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = _mat(col, rough, metal, emit)
	mi.position = pos
	add_child(mi)
	_outline(self, cm, 0.1, pos, Vector3(radius * 2.0, height, radius * 2.0))
	return mi

var _lamps: Array = []

func _lamp(pos: Vector3, col: Color, energy: float, rng := 6.0) -> void:
	var l := OmniLight3D.new()
	_lamps.append(l)
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.position = pos
	add_child(l)

## Sichtbare Wand: die lange Seite des Rechtecks, WALL_T dick (die Kollisionsbox bleibt das Originalmaß).
func _wall_size(sz: Vector3) -> Vector3:
	if sz.x >= sz.z:
		return Vector3(sz.x, 0.1, WALL_T)
	return Vector3(WALL_T, 0.1, sz.z)

## Ausrichtung eines Wandteils (Fenster, Tür) aus den Nachbarfeldern: liegt oben oder unten eine Wand,
## verläuft die Wand senkrecht (Westwand), sonst waagerecht. Gilt nur für Felder, die quadratisch sind.
func _wand_groesse(sz: Vector3, anc: Vector2i) -> Vector3:
	if sz.x != sz.z:
		return _wall_size(sz)
	var senkrecht := _ist_wand(anc + Vector2i(0, -1)) or _ist_wand(anc + Vector2i(0, 1))
	var waagerecht := _ist_wand(anc + Vector2i(-1, 0)) or _ist_wand(anc + Vector2i(1, 0))
	if senkrecht and not waagerecht:
		return Vector3(WALL_T, 0.1, sz.z)
	return Vector3(sz.x, 0.1, WALL_T)

func _ist_wand(c: Vector2i) -> bool:
	var karte: Array = cfg.target.map
	if c.y < 0 or c.y >= karte.size() or c.x < 0 or c.x >= String(karte[0]).length():
		return true
	return String(karte[c.y]).substr(c.x, 1) == "W"

var _tex := {}

const FIG_H := 1.8   # 1 Feld = 1 m: Person ca. 1,8 m
## Der Randumriss wird immer in dieser Bildhöhe berechnet: gleich breit für jede Figur und schnell genug.
const RAND_ZEILEN := 96
## Höhe des Namensschilds: frei über dem Kopf, auch aus der schrägen Sicht
const NAME_HOCH := FIG_H + 0.75

func _tex_for(key: String, pose: String) -> Texture2D:
	var k := "%s_%s" % [key, pose]
	if not _tex.has(k):
		var path := "res://assets/sprites/%s.png" % k
		if ResourceLoader.exists(path):
			_tex[k] = load(path)
		else:
			# Fehlt ein Sprite, bleibt die Person trotzdem sichtbar (Ersatzfigur statt unsichtbar)
			push_warning("Sprite fehlt: %s" % path)
			_tex[k] = load("res://assets/sprites/guard_indoor_%s.png" % pose)
	return _tex[k]

## Stehende Figur von vorn: das Richtungsbild, falls es die Figur gibt (Wache), sonst das einfache Bild.
func _stehend_vorn(key: String) -> Texture2D:
	var pfad := FigurRichtung.bild_pfad(key, FigurRichtung.pose_name("idle"), Vector2(0, 1))
	if pfad != "":
		return load(pfad)
	return _tex_for(key, "idle")

## Pixelfigur als Sprite. Steht mit den Füßen auf dem Boden und dreht sich zur Kamera.
const BODEN_OBEN := 0.1

## Der eine Schatten für alles, was auf dem Boden steht. stand: Mitte der Standfläche, groesse: Breite und Tiefe.
func _schatten(stand: Vector3, groesse: Vector2) -> MeshInstance3D:
	var flaeche := PlaneMesh.new()
	flaeche.size = groesse * GameData.SCHATTEN_GROESSE
	var mi := MeshInstance3D.new()
	mi.mesh = flaeche
	mi.material_override = _schatten_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = stand + Vector3(GameData.SCHATTEN_VERSATZ.x, 0.004, GameData.SCHATTEN_VERSATZ.y)
	mi.set_meta("stand", stand)
	return mi

## Runder, nach außen auslaufender dunkler Fleck.
func _schatten_mat() -> StandardMaterial3D:
	var verlauf := Gradient.new()
	var dunkel := Color(0, 0, 0, GameData.SCHATTEN_DECKUNG)
	verlauf.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	verlauf.colors = PackedColorArray([dunkel, Color(0, 0, 0, dunkel.a * 0.7), Color(0, 0, 0, 0)])
	var bild := GradientTexture2D.new()
	bild.gradient = verlauf
	bild.fill = GradientTexture2D.FILL_RADIAL
	bild.fill_from = Vector2(0.5, 0.5)
	bild.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = bild
	return m

func _figure(key: String) -> Node3D:
	var root := Node3D.new()
	var spr := Sprite3D.new()
	spr.name = "Sprite"
	spr.texture = _stehend_vorn(key)
	spr.pixel_size = FIG_H / float(spr.texture.get_height())
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	spr.position = Vector3(0, FIG_H * 0.5, 0)
	root.add_child(spr)
	# Umriss: dunkle Kopie des Sprites, etwas größer und ohne Tiefentest, zeigt die Figur hinter einer Wand
	var umriss := Sprite3D.new()
	umriss.name = "Umriss"
	umriss.pixel_size = spr.pixel_size * 1.1
	umriss.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	umriss.no_depth_test = true
	umriss.render_priority = -1  # immer vor der Figur gezeichnet, sonst deckt die Kopie sie zu
	umriss.modulate = Color(0.05, 0.05, 0.08, 0.9)
	umriss.position = spr.position
	umriss.visible = false
	root.add_child(umriss)
	# Dünner Randumriss in Gold: ein Ring um die Figur, damit sie auf dem Ziegel klar bleibt
	var rand := Sprite3D.new()
	rand.name = "Rand"
	rand.pixel_size = FIG_H / float(RAND_ZEILEN)
	rand.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rand.no_depth_test = true
	rand.position = spr.position
	rand.visible = false
	root.add_child(rand)
	root.add_child(_schatten(Vector3(0, BODEN_OBEN, 0), GameData.SCHATTEN_FIGUR))
	root.set_meta("key", key)
	root.set_meta("last", Vector3.ZERO)
	root.set_meta("dir", Vector2(0, 1))
	var lbl := Label3D.new()
	lbl.name = "Name"
	lbl.pixel_size = 0.01
	lbl.font_size = 34
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Dunkler Umriss: der Name bleibt lesbar, wenn er über Möbeln oder dem Tresor steht
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0, 0, 0, 0.9)
	lbl.position = Vector3(0, NAME_HOCH, 0)
	lbl.text = ""
	root.add_child(lbl)
	return root

func _cone_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## Sichtkegel wie im Grundriss: gleiche Berechnung aus der Simulation.
## Im Alarm blinken die Lampen rot.
var _flash_t := 0.0

var _cone_key := {}  # Wache -> letzter Zustand des Kegels (nur neu bauen, wenn er sich ändert)

## Dünner Randumriss: Ring aus Pixeln außerhalb der Figur, in Gold. Pro Bild einmal berechnet.
func _rand_tex(tex: Texture2D) -> Texture2D:
	var schluessel := tex.get_instance_id()
	if _rand_cache.has(schluessel):
		return _rand_cache[schluessel]
	var quelle := tex.get_image()
	quelle.convert(Image.FORMAT_RGBA8)
	if quelle.get_height() != RAND_ZEILEN:
		quelle.resize(quelle.get_width() * RAND_ZEILEN / quelle.get_height(), RAND_ZEILEN, Image.INTERPOLATE_BILINEAR)
	var b := quelle.get_width()
	var h := quelle.get_height()
	var rand := Image.create_from_data(b, h, false, Image.FORMAT_RGBA8, _umriss_bytes(quelle.get_data(), b, h))
	var t := ImageTexture.create_from_image(rand)
	_rand_cache[schluessel] = t
	return t

## Goldener Rand: alle durchsichtigen Pixel, in deren 5×5-Feld ein deckender Pixel liegt. Das Feld wird in
## einen waagerechten und einen senkrechten Durchlauf zerlegt. Das ergibt dasselbe Bild wie das volle Feld,
## aber mit weniger Zugriffen, damit der Hauptthread bei einer neuen Figurenpose kürzer hängt.
func _umriss_bytes(daten: PackedByteArray, b: int, h: int) -> PackedByteArray:
	var deckend := PackedByteArray()
	deckend.resize(b * h)
	for i in range(b * h):
		deckend[i] = 1 if daten[i * 4 + 3] >= 128 else 0
	var quer := PackedByteArray()
	quer.resize(b * h)
	for y in range(h):
		for x in range(b):
			for dx in range(-2, 3):
				var nx := x + dx
				if nx >= 0 and nx < b and deckend[y * b + nx] == 1:
					quer[y * b + x] = 1
					break
	var aus := PackedByteArray()
	aus.resize(b * h * 4)
	for y in range(h):
		for x in range(b):
			var i := y * b + x
			if deckend[i] == 1:
				continue
			for dy in range(-2, 3):
				var ny := y + dy
				if ny >= 0 and ny < h and quer[ny * b + x] == 1:
					aus[i * 4] = 242
					aus[i * 4 + 1] = 204
					aus[i * 4 + 2] = 102
					aus[i * 4 + 3] = 255
					break
	return aus
