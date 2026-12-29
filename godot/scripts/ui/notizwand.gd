class_name Notizwand
extends PanelContainer
## Die Notizwand der Planung: je Erkenntnis ein Zettel. Gelb mit Fragezeichen ist noch offen, ein Klick beschafft die
## Antwort: beobachten oder den Informanten bezahlen. Grün mit Haken ist geklärt, ein Klick zeigt die Stelle im Plan.

signal gewaehlt(id: String)
signal gefragt(id: String)

const KORK := Color(0.29, 0.2, 0.14)
const RAHMEN := Color(0.18, 0.125, 0.085)
const PAPIER_OFFEN := Color(0.98, 0.87, 0.45)
const PAPIER_GEKLAERT := GridZeichnung.NOTIZ_GRUEN
const TINTE := Color(0.1, 0.07, 0.024)
const UEBERSCHRIFT := Color(1.0, 0.886, 0.627)
const ZETTEL_HOEHE := 112.0  # kompakt: alle Zettel sollen ohne Rollen zu sehen sein
const NADEL := 18.0  # Höhe, die die Stecknadel oben braucht
const KOPF_MITTE := 12.0  # der Einstich sitzt links der Mitte, so hängt die Nadel mittig
const NEIGUNG := 0.8  # Grad, abwechselnd nach links und rechts

var zettel := {}  # Erkenntnis -> Knopf
var auswahl := ""
var meldung := Label.new()  # was die letzte Nachforschung gebracht hat
var _argwohn := Label.new()
var _ziel: Dictionary
var _liste := GridContainer.new()


func _init(ziel: Dictionary) -> void:
	_ziel = ziel
	add_theme_stylebox_override("panel", _stil(KORK, RAHMEN, 5, 8, 9))
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 10)
	add_child(spalte)
	_argwohn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_argwohn.add_theme_font_size_override("font_size", 13)
	_argwohn.add_theme_color_override("font_color", UEBERSCHRIFT)
	spalte.add_child(_argwohn)
	var rand := MarginContainer.new()  # Platz für die schiefen Ecken und Schatten
	rand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for seite in ["left", "right", "top", "bottom"]:
		rand.add_theme_constant_override("margin_" + seite, 4)
	spalte.add_child(rand)
	_liste.columns = 2
	_liste.add_theme_constant_override("h_separation", 8)
	_liste.add_theme_constant_override("v_separation", 8)
	rand.add_child(_liste)
	meldung.text = Texte.t("notiz.hilfe")
	meldung.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meldung.add_theme_font_size_override("font_size", 13)
	meldung.add_theme_color_override("font_color", UEBERSCHRIFT)
	spalte.add_child(meldung)
	zeige("")


## Baut die Zettel neu; id ist der gewählte.
func zeige(id: String) -> void:
	auswahl = id
	for c in _liste.get_children():
		_liste.remove_child(c)
		c.queue_free()
	zettel = {}
	_argwohn.text = Texte.t("notiz.argwohn") % [int(Game.argwohn.get(_ziel.id, 0)), GameData.ARGWOHN_GRENZE]
	for erkenntnis: String in GameData.ERKENNTNISSE:
		_haenge_auf(erkenntnis, GameData.ERKENNTNISSE.find(erkenntnis) + 1, erkenntnis == id)


## Ein Zettel: Zeile mit Nummer und Quelle, Überschrift, Text. Er hängt leicht schief in seinem Halter.
func _haenge_auf(id: String, nr: int, markiert: bool) -> void:
	var da := Game.kennt(_ziel.id, id)
	var zeilen := [
		["%s · %s" % [str(nr) if da else Texte.t("notiz.offen"), Texte.t("notiz.quelle." + id)], 10],
		[Texte.t(("notiz.%s" if da else "notiz.frage.%s") % id), 13],
		[inhalt(_ziel, id) if da else angebot(_ziel, id), 11]]
	var knopf := _knopf(da, markiert)
	knopf.pressed.connect(_gedrueckt.bind(id))
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 1)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	text.offset_top = NADEL + 4.0  # unter der Stecknadel
	for z in zeilen:
		var l := UI.label(z[0], z[1], TINTE, true)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(l)
	knopf.add_child(text)
	var nadel := Nadel.new()
	nadel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nadel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	nadel.offset_left = -KOPF_MITTE
	nadel.offset_right = -KOPF_MITTE
	nadel.offset_top = NADEL + 2.0  # hier sitzt die Spitze
	knopf.add_child(nadel)
	knopf.add_child(_zeichen(da))
	var halter := Control.new()
	halter.custom_minimum_size = Vector2(0, ZETTEL_HOEHE)
	halter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.minimum_size_changed.connect(func() -> void: halter.custom_minimum_size.y = maxf(ZETTEL_HOEHE, text.get_combined_minimum_size().y + NADEL + 16.0))
	knopf.set_anchors_preset(Control.PRESET_FULL_RECT)
	knopf.resized.connect(func() -> void: knopf.pivot_offset = knopf.size / 2.0)
	knopf.rotation_degrees = NEIGUNG if nr % 2 == 0 else -NEIGUNG
	halter.add_child(knopf)
	_liste.add_child(halter)
	zettel[id] = knopf


## Oben rechts auf dem Zettel: Fragezeichen solange offen, Haken wenn geklärt.
func _zeichen(da: bool) -> Label:
	var l := UI.label("✓" if da else "?", 18, TINTE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return l


## Eine seitlich eingesteckte Stecknadel: dünner Schaft, kleiner Glaskopf, die Spitze sitzt im Papier.
class Nadel extends Control:
	const KOPF := Vector2(24, -18)  # Kopf gegenüber dem Einstich
	const SCHATTEN := Color(0, 0, 0, 0.3)

	func _draw() -> void:
		var rot := GridZeichnung.NOTIZ_ROT
		var schatten_kopf := Vector2(KOPF.x + 6, KOPF.y + 13)  # flacher: die Nadel steht vom Zettel ab
		draw_line(Vector2.ZERO, schatten_kopf, SCHATTEN, 1.5, true)
		draw_circle(schatten_kopf, 5.0, SCHATTEN)
		draw_line(Vector2.ZERO, KOPF, Color(0.36, 0.37, 0.42), 2.5, true)
		draw_line(Vector2(0, -0.6), KOPF + Vector2(0, -0.6), Color(0.86, 0.88, 0.92), 1.0, true)
		draw_circle(KOPF, 5.5, rot.darkened(0.35))
		draw_circle(KOPF + Vector2(-0.5, -0.5), 4.5, rot)
		draw_circle(KOPF + Vector2(-1.8, -2.0), 1.4, Color(1, 1, 1, 0.8))
		draw_circle(Vector2.ZERO, 1.8, Color(0, 0, 0, 0.55))  # Einstich


func _gedrueckt(id: String) -> void:
	if not Game.kennt(_ziel.id, id):
		gefragt.emit(id)
		return
	zeige(id)
	gewaehlt.emit(id)


func _knopf(da: bool, markiert: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var papier := PAPIER_GEKLAERT if da else PAPIER_OFFEN
	var rand := GridZeichnung.NOTIZ_ROT if markiert else papier
	for zustand in ["normal", "hover", "pressed"]:
		var stil := _stil(papier.lightened(0.12) if zustand == "hover" else papier, rand, 3, 4, 0)
		stil.shadow_color = Color(0, 0, 0, 0.45)
		stil.shadow_size = 5
		stil.shadow_offset = Vector2(2, 3)
		b.add_theme_stylebox_override(zustand, stil)
	return b


static func _stil(farbe: Color, rand: Color, breite: int, ecke: int, innen: int) -> StyleBoxFlat:
	var stil := StyleBoxFlat.new()
	stil.bg_color = farbe
	stil.border_color = rand
	stil.set_border_width_all(breite)
	stil.set_corner_radius_all(ecke)
	stil.set_content_margin_all(innen)
	return stil


## Was ein offener Zettel anbietet, mit Dauer, Preis und Risiko.
static func angebot(ziel: Dictionary, id: String) -> String:
	if id == "informant":
		return Texte.t("notiz.tun.informant") % [int(ziel.price_intel), int(GameData.INFORMANT_STUNDEN)]
	return Texte.t("notiz.tun." + id) % int(GameData.BEOBACHTEN_STUNDEN)


## Was auf dem Zettel zu einer bekannten Erkenntnis steht: die Angaben zum Gebäude und was der Grundriss dazu zeigt.
static func inhalt(ziel: Dictionary, id: String) -> String:
	var zeilen: Array = ziel.get("facts", []).filter(func(f): return GameData.FAKT_ERKENNTNIS.get(str(f[0]), "") == id).map(func(f): return Texte.t(str(f[1])))
	match id:
		"tag":
			zeilen.append(Texte.t("plan.beutewert") % GameData.loot_text(ziel, Game.wert_stufe(ziel.id)))
		"nacht":
			zeilen = [Texte.t("notiz.keine_wache") if ziel.guards.is_empty() else Texte.t("notiz.wache_da") % ziel.guards.size()]
		"informant":
			# Ohne Alarmanlage sagt das oft schon der Fakt zur Überwachung: nicht zweimal hinschreiben
			if ziel.has("panel"):
				zeilen.push_front(_alarm_text(ziel))
			elif not ziel.get("facts", []).any(func(f): return str(f[0]) == "ueberwachung"):
				zeilen.push_front(Texte.t("notiz.kein_alarm"))
	return "\n".join(zeilen)


static func _alarm_text(ziel: Dictionary) -> String:
	var namen: Array = ziel.get("gesichert", []).map(func(g): return Texte.t(GameData.name_von(str(g))))
	return Texte.t("plan.alarm_sichert") % (", ".join(namen) if not namen.is_empty() else Texte.t("plan.alarm_keine"))


## Die Stelle im Grundriss, die zur Erkenntnis gehört; (-1, -1), wenn es keine gibt. Je Zettel nur eine Nummer.
static func stelle(ziel: Dictionary, id: String) -> Vector2i:
	match id:
		"tag":
			if ziel.points.has("eingangstuer"):
				return Sim._v2i(ziel.points.eingangstuer)
		"nacht":
			if not ziel.guards.is_empty():
				return Sim._v2i(ziel.guards[0].start)
		"informant":
			if ziel.has("panel"):
				return Sim._v2i(ziel.panel.pos)
	return Vector2i(-1, -1)


## Die Nummern im Grundriss: nur Bekanntes. Liegen zwei auf einem Feld, zählt die gewählte, sonst die erste.
static func marken(ziel: Dictionary, gewaehlt_id: String) -> Array:
	var je_feld := {}
	for id: String in GameData.ERKENNTNISSE:
		var feld := stelle(ziel, id)
		if feld.x < 0 or not Game.kennt(ziel.id, id):
			continue
		if not je_feld.has(feld) or id == gewaehlt_id:
			je_feld[feld] = {"feld": feld, "nr": GameData.ERKENNTNISSE.find(id) + 1, "id": id, "gewaehlt": id == gewaehlt_id}
	return je_feld.values()
