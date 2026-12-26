class_name EditorBefunde
extends PanelContainer
## Die Liste aller Prüfergebnisse rechts im Gebäude-Editor. Fehler stehen vor Hinweisen; ein Hinweis darf so bleiben,
## wenn es gewollt ist. Ein Klick auf einen Eintrag mit Ort meldet sein Feld.

signal feld_gewaehlt(feld: Vector2i)

const BREITE := 340.0
const FARBE_FEHLER := Color(1.0, 0.55, 0.5)
const FARBE_HINWEIS := Color(0.65, 0.82, 1.0)

var eintraege: Array[Button] = []
var _titel: Label
var _zeilen: VBoxContainer


func _init() -> void:
	custom_minimum_size = Vector2(BREITE, 0)
	visible = false
	var spalte := VBoxContainer.new()
	add_child(spalte)
	var kopf := HBoxContainer.new()
	spalte.add_child(kopf)
	var zu := UI.button("", hide, 30)
	zu.icon = UI.pfeil("rechts")
	zu.flat = true
	zu.tooltip_text = Texte.t("editor.befunde_zu")
	kopf.add_child(zu)
	_titel = Label.new()
	kopf.add_child(_titel)
	var rollen := ScrollContainer.new()
	rollen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	spalte.add_child(rollen)
	_zeilen = VBoxContainer.new()
	_zeilen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollen.add_child(_zeilen)


## befunde aus Regeln.pruefe, etagen aus der Gebäudedatei (für die Angabe, wo der Ort liegt).
func zeige(befunde: Array, etagen: Array) -> void:
	for b in eintraege:
		_zeilen.remove_child(b)
		b.queue_free()
	eintraege = []
	_titel.text = Texte.t("editor.befunde_titel") % befunde.size() if not befunde.is_empty() else Texte.t("regel.ok")
	var fehler := befunde.filter(func(b): return b.art == Regeln.HART)
	for b in fehler + befunde.filter(func(b): return b.art != Regeln.HART):
		var knopf := _eintrag(b, etagen)
		eintraege.append(knopf)
		_zeilen.add_child(knopf)


func _eintrag(befund: Dictionary, etagen: Array) -> Button:
	var hart: bool = befund.art == Regeln.HART
	var knopf := Button.new()
	knopf.text = "%s: %s" % [Texte.t("editor.befund_fehler" if hart else "editor.befund_hinweis"), satz(befund, etagen)]
	knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
	knopf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	knopf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		knopf.add_theme_color_override(name, FARBE_FEHLER if hart else FARBE_HINWEIS)
	if befund.feld != Regeln.OHNE_FELD:
		knopf.tooltip_text = Texte.t("editor.befund_springen")
		knopf.pressed.connect(func() -> void: feld_gewaehlt.emit(befund.feld))
	return knopf


## Der Hinweis in Worten, mit Gegenstand oder Punkt und Etage statt Kennungen und Koordinaten.
static func satz(befund: Dictionary, etagen: Array) -> String:
	var text := Texte.t(befund.text)
	var teil := str(befund.teil)
	if GameData.ITEMS.has(teil):
		text += " (%s)" % Texte.t(GameData.ITEMS[teil].name)
	elif Texte.t("editor.punkt.%s" % teil) != "editor.punkt.%s" % teil:
		text += " (%s)" % Texte.t("editor.punkt.%s" % teil)
	for etage in etagen:
		if befund.feld.y >= int(etage.rows[0]) and befund.feld.y < int(etage.rows[1]):
			text += " · %s" % Texte.t(str(etage.name))
	return text
