class_name Einschub
extends PanelContainer
## Ein Bereich mit Karteikarten, den man wegschieben kann. Am Rand bleiben dann die Namen der Karten stehen,
## ein Klick holt die Karte zurück. Offen oder zu und die vordere Karte merkt sich das Spiel (UI.klapp_stand).

signal umgeschaltet

var register := Register.new()
var rand := VBoxContainer.new()  # die Randleiste, nur bei zugeklapptem Bereich; der Aufrufer setzt sie neben ihn
var zu_knopf: Button
var _id := ""
var _liegt_rechts := false  # dann zeigt der Klapppfeil nach rechts
var _sonst_offen := true
var _randknoepfe := {}
var _gemerkt := ""  # die zuletzt gewählte Karte, gelesen bevor die erste neue sie überschreibt


func _init(id: String, sonst_offen: bool, liegt_rechts: bool) -> void:
	_id = id
	_sonst_offen = sonst_offen
	_liegt_rechts = liegt_rechts
	_gemerkt = str(UI.klapp_stand.get(id + ".karte", ""))
	add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.16, 0.96)))
	add_child(register)
	register.gewaehlt.connect(func(karte: String) -> void: UI.klapp_stand[_id + ".karte"] = karte)
	rand.add_theme_constant_override("separation", 8)


func add(karte: String, titel: String, seite: Control, hinten := false) -> void:
	register.add(karte, titel, seite, hinten)
	var knopf := Randknopf.new()
	knopf.pressed.connect(zeige.bind(karte))
	rand.add_child(knopf)
	_randknoepfe[karte] = knopf
	setze_titel(karte, titel)


## Nach der letzten Karte aufrufen: Schließknopf anhängen und den gemerkten Stand herstellen, sonst die Vorgabe.
func fertig(vorgabe := "") -> void:
	register.ausgleichen()
	# Der Pfeil zeigt, wohin der Bereich klappt: links nach links, der rechte Einschub nach rechts
	zu_knopf = UI.button("", func() -> void: klappe(false), 34)
	zu_knopf.icon = UI.pfeil("rechts" if _liegt_rechts else "links")
	zu_knopf.flat = true
	zu_knopf.tooltip_text = Texte.t("ui.klick_aufklappen")
	zu_knopf.size_flags_vertical = Control.SIZE_SHRINK_END
	register.kopf.add_child(zu_knopf)
	var karte := _gemerkt if _gemerkt != "" else vorgabe
	if register.karten.has(karte):
		register.waehle(karte)
	klappe(ist_offen())


func ist_offen() -> bool:
	return UI.klapp_stand.get(_id, _sonst_offen)


func zeige(karte: String) -> void:
	register.waehle(karte)
	klappe(true)


func klappe(auf: bool) -> void:
	UI.klapp_stand[_id] = auf
	visible = auf
	rand.visible = not auf
	umgeschaltet.emit()


func setze_titel(karte: String, titel: String) -> void:
	register.karten[karte].text = titel
	_randknoepfe[karte].beschrifte(titel)


## Knopf am Rand mit senkrechter Schrift.
class Randknopf:
	extends Button
	const SCHRIFT := 14
	const BREITE := 36.0
	var beschriftung := ""

	func beschrifte(text_neu: String) -> void:
		beschriftung = text_neu
		tooltip_text = text_neu
		var breit := get_theme_default_font().get_string_size(text_neu, HORIZONTAL_ALIGNMENT_LEFT, -1, SCHRIFT).x
		custom_minimum_size = Vector2(BREITE, breit + 24.0)
		queue_redraw()

	func _draw() -> void:
		var font := get_theme_default_font()
		var breit := font.get_string_size(beschriftung, HORIZONTAL_ALIGNMENT_LEFT, -1, SCHRIFT).x
		draw_set_transform(Vector2(size.x * 0.5 - 5.0, (size.y - breit) * 0.5), PI * 0.5)
		draw_string(font, Vector2.ZERO, beschriftung, HORIZONTAL_ALIGNMENT_LEFT, -1, SCHRIFT, Color(0.97, 0.85, 0.55))
