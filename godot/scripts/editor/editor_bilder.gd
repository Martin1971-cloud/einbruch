class_name EditorBilder
extends RefCounted
## Bilder für den Grundriss und die Legende des Gebäude-Editors: Möbel und Bedienstellen als Bild statt als Buchstabe.

const VITRINE := "res://assets/objekte/einrichtung/vitrine_modellbild.png"  # aus tools/modellbilder.gd

static var _ohne_rand := {}  # Pfad -> zugeschnittenes Bild


## Bild eines Zeichens der Karte. "" für Zeichen ohne Bild (Boden, Wand, Tür, Fenster, außen).
static func pfad(zeichen: String, blick := "sued") -> String:
	var typ: String = GameData.MOEBEL_TYP_FUER_CODE.get(zeichen, "")
	if typ != "":
		return GameData.MOEBEL_BILD[typ][blick]
	match zeichen:
		"C":
			return VITRINE
		"T":
			return GameData.TREPPE_AUFWAERTS
	return ""


## Das Bild ohne seinen leeren Rand, damit das Motiv die ganze Fläche nutzt.
static func bild(zeichen: String, blick := "sued") -> Texture2D:
	return zugeschnitten(pfad(zeichen, blick))


static func zugeschnitten(p: String) -> Texture2D:
	if p == "" or not ResourceLoader.exists(p):
		return null
	if not _ohne_rand.has(p):
		var ganz: Texture2D = load(p)
		var teil := AtlasTexture.new()
		teil.atlas = ganz
		teil.region = Rect2(ganz.get_image().get_used_rect())
		_ohne_rand[p] = teil
	return _ohne_rand[p]


## Was der Grundriss zeichnet: je Möbel ein Bild über seine Grundfläche, je übrigem Feld mit Bild eines.
## moebel sind Einträge der Möbel-Liste, schon mit "blick". Ergebnis: {feld, groesse, bild}.
static func im_grundriss(karte: Array, moebel: Array) -> Array:
	var out := []
	var belegt := {}
	for o in moebel:
		var t := bild(o.code, o.blick)
		if t == null:
			continue
		for f in GebaeudeMoebel.belegt(o):
			belegt[f] = true
		out.append({"feld": GebaeudeMoebel.anker(o), "groesse": Vector2i(int(o.breite), int(o.tiefe)), "bild": t})
	for y in karte.size():
		for x in String(karte[y]).length():
			var f := Vector2i(x, y)
			var t := bild(String(karte[y])[x]) if not belegt.has(f) else null
			if t != null:
				out.append({"feld": f, "groesse": Vector2i.ONE, "bild": t})
	return out


## Bilder der Beute, die ohne Möbel da liegt oder an der Wand hängt: {feld, groesse, bild, wand}. "wand" nennt bei
## Gemälden die Richtung von der Wand in den Raum, sonst "". Beute auf einem Möbel zeigt nur ihren Punkt.
static func beute(d: Dictionary, belegt: Array) -> Array:
	var out := []
	for l in d.get("loot", []):
		var feld := Sim._v2i(l.pos)
		var item: Dictionary = GameData.ITEMS.get(l.id, {})
		var symbol: String = item.get("icon", "")
		if symbol == "" or feld in belegt:
			continue
		var t := zugeschnitten("res://assets/icons/loot/%s.png" % symbol)
		if t != null:
			var wand := GebaeudeBeute.wand_blick(d, feld) if item.get("unter", "") == "gemaelde" else ""
			out.append({"feld": feld, "groesse": Vector2i.ONE, "bild": t, "wand": wand})
	return out


## Bilder der Dekoliste: {feld, groesse, platz, bild, fuellen}. "platz" ist die genaue Fläche in Feldern, Teppiche und
## Reihenmöbel füllen sie ganz. Flaches kommt zuerst, damit Möbel darauf stehen. Wandbilder ("bild") haben kein Möbelbild.
static func deko(eintraege: Array) -> Array:
	var flach := []
	var stehend := []
	for e in eintraege:
		var art := str(e.kind)
		if not GameData.MOEBEL_BILD.has(art):
			continue
		var sb := float(Sim.SUB)
		var platz := Rect2(e.rect[0] / sb, e.rect[1] / sb, (e.rect[2] - e.rect[0]) / sb, (e.rect[3] - e.rect[1]) / sb)
		var modell: Dictionary = GameData.MOEBEL_MODELL[art]
		var blick := str(e.get("blick", "sued"))
		if modell.get("strecken", false):
			blick = ExecWelt.laengs_blick(blick, platz.size)
		var bild_dazu := zugeschnitten(GameData.MOEBEL_BILD[art][blick])
		if bild_dazu == null:
			continue
		var eintrag := {"feld": Vector2i(platz.position.floor()), "groesse": Vector2i(platz.size.ceil()), "platz": platz,
			"bild": bild_dazu, "fuellen": modell.get("flach", false) or modell.get("strecken", false)}
		(flach if modell.get("flach", false) else stehend).append(eintrag)
	return flach + stehend


## Wohin ein Bild in seiner Fläche kommt: füllend oder eingepasst, ohne verzerrt zu werden.
static func lage(flaeche: Rect2, tex: Texture2D, fuellen: bool) -> Rect2:
	if fuellen:
		return flaeche
	var mass: Vector2 = tex.get_size()
	var faktor := minf(flaeche.size.x / mass.x, flaeche.size.y / mass.y)
	return Rect2(flaeche.get_center() - mass * faktor / 2.0, mass * faktor)


## Zeichen vor einem Legendeneintrag: das Bild, sonst ein Farbfeld mit hellem Rand, damit auch Dunkles zu sehen ist.
static func legende(zeichen: String, farbe: Color) -> Control:
	var t := bild(zeichen)
	if t != null:
		var r := TextureRect.new()
		r.texture = t
		r.custom_minimum_size = Vector2(22, 22)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return r
	var feld := Panel.new()
	feld.custom_minimum_size = Vector2(14, 14)
	feld.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.set_border_width_all(1)
	sb.border_color = Color(0.8, 0.8, 0.85)
	feld.add_theme_stylebox_override("panel", sb)
	return feld
