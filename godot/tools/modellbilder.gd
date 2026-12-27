extends SceneTree
## Erzeugt aus den 3D-Modellen des Spiels die Bilder ohne Hintergrund:
## - Gebäude-Editor: Vitrine und Möbelmodelle (je Blickrichtung) im Winkel der Spielkamera.
## - Planungsfenster: Vitrine von oben, zu und offen.
## Nach neuen Modellen erneut ausführen:
##   xvfb-run -a godot --path . --script res://tools/modellbilder.gd   (danach: godot --headless --path . --import)

const VITRINE := "res://assets/objekte/einrichtung/vitrine_modellbild.png"
const VON_OBEN := "res://assets/objekte/zustand/2d/vitrine_%s.png"
const MOEBEL := "res://assets/objekte/einrichtung/modellbilder"
const SCHRAEG := 55.0  # wie die Spielkamera (ExecGrund.CAM_NEIGUNG)
const SENKRECHT := 90.0
const KANTE := 512
const OFFEN_HELLIGKEIT := 0.5
const KANTE_MOEBEL := 256
const BLICKE := ["sued", "ost", "nord", "west"]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MOEBEL))
	var buehne := _buehne()
	await process_frame  # erst dann stehen die Knoten im Baum und haben eine Lage in der Welt
	var vitrine: String = GameData.VITRINE_MODELL.pfad
	_speichere(await _foto(buehne, vitrine, SCHRAEG), VITRINE)
	_speichere(_quadrat(await _foto(buehne, vitrine, SENKRECHT)), VON_OBEN % "zu")
	var offen := await _foto(buehne, vitrine, SENKRECHT, 0.0, "Glasdeckel")
	offen.adjust_bcs(OFFEN_HELLIGKEIT, 1.0, 1.0)  # dunkles Inneres, damit man offen und zu im Plan unterscheidet
	_speichere(_quadrat(offen), VON_OBEN % "offen")
	buehne.size = Vector2i(KANTE_MOEBEL, KANTE_MOEBEL)
	for typ in GameData.MOEBEL_MODELL:
		var eintrag: Dictionary = GameData.MOEBEL_MODELL[typ]
		for blick in BLICKE:
			var dreh := ExecWelt._blick_winkel(blick) - ExecWelt._blick_winkel(eintrag.front)
			_speichere(await _foto(buehne, eintrag.pfad, SCHRAEG, dreh, "", _laenge(typ)), "%s/%s_%s.png" % [MOEBEL, typ, blick])
	quit()


## Felder, auf deren Länge ein Reihenmöbel gestreckt wird (wie im Spiel); 0 für alle anderen und die Theke ohne feste Länge.
func _laenge(typ: String) -> float:
	if not GameData.MOEBEL_MODELL[typ].get("strecken", false):
		return 0.0
	for code in GameData.MOEBEL_GROESSE:
		if GameData.MOEBEL_TYP_FUER_CODE[code] == typ:
			return float(GameData.MOEBEL_GROESSE[code].x)
	return 0.0


func _speichere(bild: Image, ziel: String) -> void:
	bild.save_png(ProjectSettings.globalize_path(ziel))


## Auf ein Quadrat ergänzt: der Grundriss streckt das Bild auf das Feld, das Modell soll dabei nicht verzerren.
func _quadrat(bild: Image) -> Image:
	var kante := maxi(bild.get_width(), bild.get_height())
	var ganz := Image.create_empty(kante, kante, false, bild.get_format())
	ganz.blit_rect(bild, Rect2i(Vector2i.ZERO, bild.get_size()), (ganz.get_size() - bild.get_size()) / 2)
	return ganz


func _buehne() -> SubViewport:
	var buehne := SubViewport.new()
	buehne.size = Vector2i(KANTE, KANTE)
	buehne.transparent_bg = true
	buehne.own_world_3d = true
	buehne.msaa_3d = Viewport.MSAA_4X
	buehne.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(buehne)
	var welt := WorldEnvironment.new()
	welt.environment = Environment.new()
	welt.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	welt.environment.ambient_light_color = Color.WHITE
	welt.environment.ambient_light_energy = 0.3
	buehne.add_child(welt)
	var sonne := DirectionalLight3D.new()
	sonne.rotation_degrees = Vector3(-60, 25, 0)
	sonne.light_energy = 0.6
	buehne.add_child(sonne)
	var kamera := Camera3D.new()
	kamera.name = "Kamera"
	kamera.projection = Camera3D.PROJECTION_ORTHOGONAL
	buehne.add_child(kamera)
	return buehne


## Ein Bild des Modells, auf das Motiv beschnitten. "ohne" nennt einen Teil, der fehlen soll.
func _foto(buehne: SubViewport, pfad: String, neigung: float, dreh := 0.0, ohne := "", laenge := 0.0) -> Image:
	var halter := Node3D.new()
	var modell := (load(pfad) as PackedScene).instantiate() as Node3D
	halter.add_child(modell)
	var offene_tuer := modell.find_child("Tuer_offen", true, false)
	if offene_tuer:  # Bilder zeigen den Tresor geschlossen
		offene_tuer.free()
	buehne.add_child(halter)
	if laenge > 0.0:
		modell.scale.x = laenge / _box(modell).size.x
	halter.rotation.y = dreh
	var spiel := ExecWelt.new()  # dasselbe Glas wie im Spiel
	spiel._verglasen(modell)
	spiel.free()
	var box := _box(halter)
	if ohne != "":
		(modell.find_child(ohne, true, false) as Node3D).visible = false
	var kamera: Camera3D = buehne.get_node("Kamera")
	var r := deg_to_rad(neigung)
	var mitte := box.get_center()
	kamera.size = box.size.length()
	var hoch := Vector3.FORWARD if neigung == SENKRECHT else Vector3.UP
	kamera.look_at_from_position(mitte + Vector3(0.0, sin(r), cos(r)) * 10.0, mitte, hoch)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var bild := buehne.get_texture().get_image()
	halter.free()
	return bild.get_region(bild.get_used_rect())


func _box(wurzel: Node3D) -> AABB:
	var gesamt := AABB()
	var erste := true
	for mi: MeshInstance3D in wurzel.find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		gesamt = b if erste else gesamt.merge(b)
		erste = false
	return gesamt
