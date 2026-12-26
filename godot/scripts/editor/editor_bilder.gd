class_name EditorBilder
extends RefCounted
## Bilder für den Grundriss und die Legende des Gebäude-Editors: Möbel und Bedienstellen als Bild statt als Buchstabe.

const VITRINE := "res://assets/objekte/einrichtung/vitrine_modellbild.png"  # aus tools/modellbilder.gd

static var eigene_typen := {}  # typ_fuer_code des geladenen Gebäudes
static var _ohne_rand := {}  # Pfad -> zugeschnittenes Bild


## Bild eines Zeichens der Karte. "" für Zeichen ohne Bild (Boden, Wand, Tür, Fenster, außen). Hat das Gebäude eigene
## Möbeltypen, zeigt der Editor diese, wie das Spiel.
static func pfad(zeichen: String, blick := "sued") -> String:
	var typ: String = eigene_typen.get(zeichen, GameData.MOEBEL_TYP_FUER_CODE.get(zeichen, ""))
	if typ != "":
		return GameData.MOEBEL_BILD.get(typ, {}).get(blick, "")
	match zeichen:
		"H":
			return GameData.THEKE_BILD
		"K":
			return GameData.KASSE_AUFSATZ_BILD
		"C":
			return VITRINE
		"S":
			return GameData.SAFE_KORPUS_BILD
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


## Zusammenhängende gerade Reihen eines Zeichens: erst nach rechts, ein einzelnes Feld auch nach unten.
static func reihen(karte: Array, zeichen: String) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var belegt := {}
	var ist := func(f: Vector2i) -> bool:
		return f.y < karte.size() and f.x < String(karte[f.y]).length() and String(karte[f.y])[f.x] == zeichen and not belegt.has(f)
	for y in karte.size():
		for x in String(karte[y]).length():
			var feld := Vector2i(x, y)
			if not ist.call(feld):
				continue
			var richtung := Vector2i.RIGHT if ist.call(feld + Vector2i.RIGHT) else Vector2i.DOWN
			var ende := feld
			while ist.call(ende):
				belegt[ende] = true
				ende += richtung
			out.append(Rect2i(feld, ende - richtung - feld + Vector2i.ONE))
	return out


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
