class_name EditorModus
extends PanelContainer
## Rahmen und Schild um den Grundriss: zeigt, ob ein Klick etwas verändert. Ohne Werkzeug ist der Rahmen unsichtbar,
## mit Werkzeug oder Kachel farbig. Die Breite bleibt gleich, damit der Grundriss beim Wechsel nicht springt.

const SCHARF_FARBE := Color(1.0, 0.55, 0.1)
const RAHMEN := 4

var schild := Label.new()
var scharf := false
var _stil := StyleBoxFlat.new()


func _init(inhalt: Control) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stil.bg_color = Color(0, 0, 0, 0)
	_stil.set_border_width_all(RAHMEN)
	_stil.set_content_margin_all(RAHMEN)
	add_theme_stylebox_override("panel", _stil)
	var spalte := VBoxContainer.new()
	add_child(spalte)
	schild.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	schild.clip_text = true
	spalte.add_child(schild)
	spalte.add_child(inhalt)
	zeige("", false)


## name ist das aktive Werkzeug oder die Kachel, "" für die Auswahl. einmal: nach dem Setzen endet das Werkzeug.
func zeige(name: String, einmal: bool) -> void:
	scharf = name != ""
	_stil.border_color = SCHARF_FARBE if scharf else Color(0, 0, 0, 0)
	schild.modulate = SCHARF_FARBE if scharf else Color(1, 1, 1, 0.7)
	if not scharf:
		schild.text = Texte.t("editor.modus_neutral")
	else:
		schild.text = Texte.t("editor.modus_einmal" if einmal else "editor.modus_scharf") % name
