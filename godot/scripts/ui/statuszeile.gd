class_name Statuszeile
extends HBoxContainer
## Die Kennzahlen des Plans in einer Zeile: kurz sichtbar, die Einzelheiten beim Darüberfahren.

const FELDER := ["urteil", "dauer", "konto", "gewinn", "beute", "laerm", "fehler"]
const NEUTRAL := Color(0.88, 0.9, 0.94)
const GUT := Color(0.55, 0.9, 0.55)
const WARNUNG := Color(1.0, 0.8, 0.35)
const SCHLECHT := Color(1.0, 0.55, 0.5)

var felder := {}  # Name -> Label


func _init() -> void:
	add_theme_constant_override("separation", 20)
	for name in FELDER:
		var l := Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_STOP  # sonst gibt es keinen Tooltip
		l.add_theme_font_size_override("font_size", 14)
		if name == "urteil":
			# Der Grund eines Abbruchs ist lang: er bekommt den freien Platz
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(l)
		felder[name] = l


func setze(name: String, text: String, farbe: Color, einzelheiten := "") -> void:
	var l: Label = felder[name]
	l.text = text
	l.add_theme_color_override("font_color", farbe)
	l.tooltip_text = ohne_auszeichnung(einzelheiten if einzelheiten != "" else text)


## Tooltips kennen keine BBCode-Auszeichnung.
static func ohne_auszeichnung(text: String) -> String:
	var muster := RegEx.create_from_string("\\[/?(b|color|font_size)[^\\]]*\\]")
	return muster.sub(text, "", true)
