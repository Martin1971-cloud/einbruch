class_name EditorPalette
extends HBoxContainer
## Die Leiste links im Gebäude-Editor: Kategorien als Knöpfe, ein Klick klappt die Bildkacheln daneben auf. Die
## gewählte Kachel setzt beim Klick in den Grundriss. Beim Öffnen des Editors ist alles zugeklappt.
## Was unter welcher Kategorie steht, legt allein daten/katalog.json fest: nach dem, was das Ding für den Spieler ist.

## Die gewählte Kachel als {kind, param, material, quer, name, bild}; leer, wenn die Wahl aufgehoben ist.
signal gewaehlt(eintrag: Dictionary)

const KATEGORIEN := ["bauen", "moebel", "beute", "deko", "flaechen"]
const KACHEL := Vector2(124, 124)
const BREITE := 268
const RAHMEN := Color(1.0, 0.82, 0.2)  # Rand der gewählten Kachel und der offenen Kategorie

var offen := ""  # die aufgeklappte Kategorie, "" wenn keine
var kategorie_knoepfe := {}
var inhalte := {}  # Kategorie -> VBoxContainer
var kacheln: Array[Button] = []
var _fach: PanelContainer
var _gruppe := ButtonGroup.new()


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_gruppe.allow_unpress = true
	var spalte := VBoxContainer.new()
	add_child(spalte)
	_fach = PanelContainer.new()
	_fach.custom_minimum_size = Vector2(BREITE, 0)
	_fach.visible = false
	add_child(_fach)
	var rollen := ScrollContainer.new()
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_fach.add_child(rollen)
	var stapel := VBoxContainer.new()
	stapel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollen.add_child(stapel)
	for id in KATEGORIEN:
		var knopf := UI.button(Texte.t("editor.reiter_%s" % id), oeffne.bind(id))
		knopf.custom_minimum_size = Vector2(92, 44)
		knopf.focus_mode = Control.FOCUS_NONE
		spalte.add_child(knopf)
		kategorie_knoepfe[id] = knopf
		var inhalt := VBoxContainer.new()
		inhalt.visible = false
		stapel.add_child(inhalt)
		inhalte[id] = inhalt
	_fuelle_bauen()
	_fuelle_moebel("moebel")
	_fuelle_moebel("deko")
	_fuelle_stuecke()
	_fuelle_beute()


## Klappt eine Kategorie auf; ein zweiter Klick auf dieselbe klappt sie wieder zu.
func oeffne(id: String) -> void:
	offen = "" if offen == id else id
	_fach.visible = offen != ""
	for k in KATEGORIEN:
		inhalte[k].visible = k == offen
		UI.markiere(kategorie_knoepfe[k], k == offen)


func abwaehlen() -> void:
	for k in kacheln:
		k.set_pressed_no_signal(false)


## Die Möbelkacheln neu bebildern, nachdem ein Gebäude mit anderen Möbeltypen geladen wurde.
func zeige_bilder() -> void:
	for k in kacheln:
		var e: Dictionary = k.get_meta("eintrag")
		if e.kind == "moebel":
			e.bild = EditorBilder.pfad(e.param)
			(k.find_children("*", "TextureRect", true, false)[0] as TextureRect).texture = _bild(e.bild)


## Die Kachel zu einer Aktion, oder null.
func kachel(kind: String, param: String, material := "", quer := false) -> Button:
	for k in kacheln:
		var e: Dictionary = k.get_meta("eintrag")
		if e.kind == kind and e.param == param and e.material == material and e.quer == quer:
			return k
	return null


## Eine Kachel mit Bild oben und Name darunter; die gedrückte hat einen gelben Rand.
static func bildkachel(text: String, bild: Texture2D) -> Button:
	var knopf := Button.new()
	knopf.toggle_mode = true
	knopf.focus_mode = Control.FOCUS_NONE
	knopf.custom_minimum_size = KACHEL
	knopf.set_meta("name", text)
	_fuelle_kachel(knopf, text, bild)
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.08, 0.08, 0.08)
	stil.border_color = RAHMEN
	stil.set_border_width_all(4)
	stil.set_content_margin_all(6)
	for zustand in ["pressed", "hover_pressed"]:
		knopf.add_theme_stylebox_override(zustand, stil)
	return knopf


## Bild oben, Name darunter in eigener Höhe, damit auch zwei Zeilen das Bild nicht überdecken.
static func _fuelle_kachel(knopf: Button, text: String, bild: Texture2D) -> void:
	var inhalt := VBoxContainer.new()
	inhalt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knopf.add_child(inhalt)
	var flaeche := TextureRect.new()
	flaeche.texture = bild
	flaeche.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flaeche.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flaeche.size_flags_vertical = Control.SIZE_EXPAND_FILL
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inhalt.add_child(flaeche)
	var name := Label.new()
	name.name = "Name"
	name.text = text
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Die Schrift wird kleiner, bis auch ein Wort wie „Kopfsteinpflaster“ ganz passt
	var groesse := ThemeDB.fallback_font_size - 2
	while groesse > 9 and laengstes_wort(text, groesse) > KACHEL.x - 14.0:
		groesse -= 1
	name.add_theme_font_size_override("font_size", groesse)
	inhalt.add_child(name)


static func laengstes_wort(text: String, groesse: int) -> float:
	var breite := 0.0
	for wort in text.split(" "):
		breite = maxf(breite, ThemeDB.fallback_font.get_string_size(wort, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x)
	return breite


## Überschrift und darunter ein Raster aus zwei Kacheln je Zeile.
func _abschnitt(kategorie: String, titel: String) -> GridContainer:
	var kopf := Label.new()
	kopf.text = titel
	inhalte[kategorie].add_child(kopf)
	var raster := GridContainer.new()
	raster.columns = 2
	inhalte[kategorie].add_child(raster)
	return raster


## Abschnitt, der zugeklappt beginnt: die Deko-Bibliothek wäre sonst eine sehr lange Liste.
func _klappabschnitt(kategorie: String, titel: String, anzahl: int) -> GridContainer:
	var kopf := Button.new()
	kopf.text = "%s (%d)" % [titel, anzahl]
	kopf.toggle_mode = true
	kopf.focus_mode = Control.FOCUS_NONE
	kopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
	inhalte[kategorie].add_child(kopf)
	var raster := GridContainer.new()
	raster.columns = 2
	raster.visible = false
	inhalte[kategorie].add_child(raster)
	kopf.toggled.connect(func(offen: bool): raster.visible = offen)
	return raster


func _kachel_in(raster: GridContainer, name: String, bild: String, aktion: Dictionary) -> void:
	var eintrag := {"param": "", "material": "", "quer": false, "name": name, "bild": bild}
	eintrag.merge(aktion, true)
	var knopf := bildkachel(name, _bild(bild))
	knopf.button_group = _gruppe
	knopf.tooltip_text = name
	knopf.set_meta("eintrag", eintrag)
	knopf.toggled.connect(func(an: bool) -> void:
		if an:
			gewaehlt.emit(eintrag)
		elif _gruppe.get_pressed_button() == null:
			gewaehlt.emit({}))
	raster.add_child(knopf)
	kacheln.append(knopf)


static func _bild(pfad: String) -> Texture2D:
	return EditorBilder.zugeschnitten(pfad)


func _fuelle_bauen() -> void:
	var tuer := "res://assets/objekte/zustand/2d/tuer_zu.png"
	var stahl := "res://assets/objekte/zustand/2d/stahltuer_zu.png"
	var fenster := "res://assets/objekte/zustand/2d/fenster_intakt.png"
	var wand := _abschnitt("bauen", Texte.t("editor.gruppe_waende"))
	_kachel_in(wand, Texte.t("editor.feld_wand"), GameData.WAND_BILD, {"kind": "zeichen", "param": "W"})
	_kachel_in(wand, Texte.t("editor.feld_boden"), "res://assets/tiles/%s.png" % GameData.OBERFLAECHEN[GameData.OBERFLAECHE_STANDARD.boden].datei, {"kind": "zeichen", "param": "."})
	var tueren := _abschnitt("bauen", Texte.t("editor.gruppe_tuer"))
	for m in ["holz", "stahl"]:
		var material := Texte.t("editor.material_%s" % m)
		var bild: String = tuer if m == "holz" else stahl
		_kachel_in(tueren, Texte.t("editor.kachel_innentuer") % material, bild, {"kind": "zeichen", "param": "D", "material": m})
		_kachel_in(tueren, Texte.t("editor.kachel_aussentuer") % material, bild, {"kind": "eingang_setzen", "material": m})
	var glas := _abschnitt("bauen", Texte.t("editor.gruppe_fenster"))
	_kachel_in(glas, Texte.t("editor.kachel_fenster"), fenster, {"kind": "zeichen", "param": "F"})
	_kachel_in(glas, Texte.t("editor.kachel_fenster_sicher"), fenster, {"kind": "fenster_sicher"})
	var mehr := _abschnitt("bauen", Texte.t("editor.gruppe_wege"))
	_kachel_in(mehr, Texte.t("editor.kachel_treppe"), GameData.TREPPE_AUFWAERTS, {"kind": "treppe_start"})
	_kachel_in(mehr, Texte.t("editor.kachel_fluchtwagen"), "res://assets/icons/car.png", {"kind": "fluchtwagen"})


## Möbel und Deko: die Gruppen aus dem Katalog, je Stück eine Kachel, lange Stücke auch quer.
func _fuelle_moebel(kategorie: String) -> void:
	for gruppe in GameData.KATALOG[kategorie]:
		var raster := _abschnitt(kategorie, Texte.t("editor.kat_%s" % gruppe.gruppe))
		for code: String in gruppe.eintraege:
			for quer in ([false, true] if GebaeudeMoebel.dreibar(code) else [false]):
				var g := GebaeudeMoebel.groesse_von(code, quer)
				var name := Texte.t("editor.kachel_moebel") % [moebel_name(code), g.x, g.y]
				_kachel_in(raster, name, EditorBilder.pfad(code), {"kind": "moebel", "param": code, "quer": quer})


## Zierstücke unter „Deko“: keine Zeichen der Karte, sondern Einträge der Dekoliste.
func _fuelle_stuecke() -> void:
	for gruppe in GameData.KATALOG.stuecke:
		var raster := _klappabschnitt("deko", Texte.t("editor.kat_%s" % gruppe.gruppe), gruppe.eintraege.size())
		for e in gruppe.eintraege:
			var name := Texte.t("editor.kachel_moebel") % [Texte.t("deko.%s" % e.art), int(e.breite), int(e.tiefe)]
			_kachel_in(raster, name, GameData.MOEBEL_BILD[e.art].sued, {"kind": "deko", "param": e.art})


static func moebel_name(code: String) -> String:
	return Texte.t(("code.%s" if code in GebaeudeMoebel.BEDIENSTELLEN else "moebel.%s") % code.to_lower())


func _fuelle_beute() -> void:
	for gruppe in GameData.KATALOG.beute:
		var raster := _abschnitt("beute", Texte.t("editor.kat_%s" % gruppe.gruppe))
		for id: String in gruppe.eintraege:
			var it: Dictionary = GameData.ITEMS[id]
			var bild := "res://assets/icons/loot/%s.png" % it.get("icon", "")
			_kachel_in(raster, Texte.t(it.name), bild, {"kind": "beute_setzen", "param": id})


## Warum die Kachel auf diesem Feld nicht geht, als Textschlüssel; "" wenn sie passt. zeichen ist das Bauteil auf
## dem Feld, beute sagt, ob dort schon ein Gegenstand liegt. Alles Weitere prüft der Befehl selbst.
static func sperrgrund(e: Dictionary, zeichen: String, beute: bool) -> String:
	match e.kind:
		"zeichen":
			if e.param == "W":
				return "" if zeichen in [".", "o"] else "editor.nur_boden"
			if e.param == ".":
				return "" if zeichen in ["o", "W"] else "editor.nur_aussen_wand"
			return "" if zeichen == "W" else "editor.nur_wand"
		"eingang_setzen", "fenster_sicher":
			return "" if zeichen == "W" else "editor.nur_wand"
		"fluchtwagen":
			return "" if zeichen == "o" else "editor.nur_aussen"
		"moebel":
			return "" if zeichen == "." else "moebel.nicht_frei"
		"beute_setzen":
			if beute:
				return "editor.beute_belegt"
			return "editor.beute_feld" if zeichen == "" or zeichen in GebaeudeBeute.OHNE_BEUTE else ""
	return ""
