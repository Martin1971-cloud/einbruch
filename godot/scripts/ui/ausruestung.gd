class_name Ausruestung
extends VBoxContainer
## Ausrüstung in der Planung: je Person eine Karte mit Porträt und Kleidungsplätzen zum Anklicken, darunter das
## Werkzeug. Werkzeug steht immer allen zur Verfügung; fehlt für ein bekanntes Hindernis das passende, steht es rot dabei.

signal geaendert

const ICON := "res://assets/icons/handel/%s.svg"
const GOLD := Color(0.89, 0.71, 0.35)
const ROT := Color(1.0, 0.5, 0.4)

var knoepfe := {}  # Person -> {Kleidung -> Knopf}
var person_tip := Callable()  # Angaben beim Zeigen auf Bild und Name: (crew id) -> String
var namen := {}  # Person -> Zeile mit Bild und Name
var werkzeug := HFlowContainer.new()
var hinweis := Label.new()  # erklärt die roten Werkzeuge, nur wenn welche fehlen
var _ziel: Dictionary


func _init(ziel: Dictionary) -> void:
	_ziel = ziel
	add_theme_constant_override("separation", 6)
	add_child(_kopf("plan.kleidung"))
	_baue_kleidung()
	add_child(_kopf("plan.werkzeug"))
	werkzeug.add_theme_constant_override("h_separation", 6)
	werkzeug.add_theme_constant_override("v_separation", 6)
	add_child(werkzeug)
	hinweis.text = Texte.t("plan.werkzeug_fehlt")
	hinweis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hinweis.add_theme_font_size_override("font_size", 12)
	hinweis.add_theme_color_override("font_color", ROT)
	add_child(hinweis)


## Nach jeder Planänderung: states sind die Schlösser und Türen aus der Vorschau.
func zeige(states: Dictionary) -> void:
	for alt in werkzeug.get_children():
		werkzeug.remove_child(alt)
		alt.queue_free()
	for tid in GameData.TOOLS:
		if Game.tools_owned.has(tid):
			werkzeug.add_child(_marke(tid, false))
	var luecken := fehlendes(_ziel, states)
	for tid: String in luecken:
		werkzeug.add_child(_marke(tid, true))
	hinweis.visible = not luecken.is_empty()
	# Etage und Wartebefehle ändern sich mit dem Plan
	for id: String in namen:
		namen[id].tooltip_text = person_tip.call(id) if person_tip.is_valid() else ""


## Je Hindernis ohne passendes Werkzeug das billigste, das helfen würde. Die Alarmanlage zählt erst, wenn sie bekannt ist.
static func fehlendes(ziel: Dictionary, states: Dictionary) -> Array:
	var arten := {}
	for st: Dictionary in states.values():
		if st.get("locked", false):
			arten[str(st.get("needs", "schloss"))] = true
	if ziel.has("panel") and Game.kennt(ziel.id, "informant"):
		arten["alarm"] = true
	var out: Array = []
	for art: String in arten:
		var passend: Array = GameData.TOOLS.keys().filter(func(t): return GameData.TOOLS[t].obj == art)
		if passend.is_empty() or passend.any(func(t): return Game.tools_owned.has(t)):
			continue
		passend.sort_custom(func(a, b): return int(GameData.TOOLS[a].price) < int(GameData.TOOLS[b].price))
		out.append(passend[0])
	return out


func _kopf(schluessel: String) -> Label:
	return UI.label(Texte.t(schluessel), 13, Color(0.97, 0.85, 0.55))


## Ein Werkzeug als Marke mit Zeichen und Name; fehlende sind rot umrandet.
func _marke(tid: String, fehlt: bool) -> PanelContainer:
	var marke := PanelContainer.new()
	marke.add_theme_stylebox_override("panel", _rahmen(ROT if fehlt else Color(0.3, 0.33, 0.4), 3))
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 5)
	var bild := TextureRect.new()
	bild.texture = load(ICON % tid)
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bild.custom_minimum_size = Vector2(20, 20)
	zeile.add_child(bild)
	zeile.add_child(UI.label(Texte.t(GameData.TOOLS[tid].name), 12, ROT if fehlt else Color(0.9, 0.9, 0.92)))
	marke.add_child(zeile)
	return marke


static func _rahmen(rand: Color, innen: int, grund := Color(0.09, 0.11, 0.16)) -> StyleBoxFlat:
	var stil := StyleBoxFlat.new()
	stil.bg_color = grund
	stil.border_color = rand
	stil.set_border_width_all(1)
	stil.set_corner_radius_all(6)
	stil.set_content_margin_all(innen)
	return stil


func _baue_kleidung() -> void:
	var stuecke: Array = GameData.GEAR.keys().filter(func(g): return g != "none" and Game.gear_owned.has(g))
	if stuecke.is_empty():
		add_child(UI.label(Texte.t("plan.kleidung_keine"), 13, Color(0.55, 0.6, 0.66)))
		return
	for person: Dictionary in Game.team:
		add_child(_karte(person, stuecke))


func _karte(person: Dictionary, stuecke: Array) -> PanelContainer:
	var karte := PanelContainer.new()
	karte.add_theme_stylebox_override("panel", _rahmen(Color(0.3, 0.33, 0.4), 3))
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 6)
	namen[person.id] = _wer(person)
	zeile.add_child(namen[person.id])
	knoepfe[person.id] = {}
	for gid: String in stuecke:
		var knopf := _platz(person, gid)
		knoepfe[person.id][gid] = knopf
		zeile.add_child(knopf)
	karte.add_child(zeile)
	return karte


## Porträt mit dem Vornamen daneben.
func _wer(person: Dictionary) -> HBoxContainer:
	var wer := HBoxContainer.new()
	wer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wer.add_theme_constant_override("separation", 8)
	var pfad := GameData.portrait_path(person.id)
	if pfad != "" and ResourceLoader.exists(pfad):
		var bild := TextureRect.new()
		bild.texture = load(pfad)
		bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bild.custom_minimum_size = Vector2(30, 36)
		wer.add_child(bild)
	wer.add_child(UI.label(str(person.name).get_slice(" ", 0), 13, Color(0.9, 0.9, 0.92)))
	return wer


## Ein Kleidungsplatz: angeklickt trägt die Person das Stück, golden umrandet.
func _platz(person: Dictionary, gid: String) -> Button:
	var g: Dictionary = GameData.GEAR[gid]
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.button_pressed = person.get("gear", []).has(gid)
	b.icon = load(ICON % gid)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(46, 36)
	b.tooltip_text = "%s\n%s" % [Texte.t(g.name), Texte.t("handel.kleidung_info") % [roundi(g.ev * 100.0), roundi(g.noise * 100.0), roundi(g.vis * 100.0)]]
	for zustand in ["normal", "hover"]:
		b.add_theme_stylebox_override(zustand, _rahmen(Color(0.3, 0.33, 0.4), 4))
	for zustand in ["pressed", "hover_pressed"]:
		var an := _rahmen(GOLD, 4, Color(0.3, 0.23, 0.09))
		an.set_border_width_all(2)
		b.add_theme_stylebox_override(zustand, an)
	for farbe in ["icon_normal_color", "icon_hover_color"]:
		b.add_theme_color_override(farbe, Color(1, 1, 1, 0.35))  # nicht getragen: blass
	b.toggled.connect(_waehle.bind(gid, person))
	return b


func _waehle(an: bool, gid: String, person: Dictionary) -> void:
	var gewaehlt: Array = person.get("gear", []).duplicate()
	gewaehlt.erase(gid)
	if an:
		gewaehlt.append(gid)
	person["gear"] = gewaehlt
	Game.kleidung[person.id] = gewaehlt
	geaendert.emit()
