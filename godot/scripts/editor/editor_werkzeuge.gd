class_name EditorWerkzeuge
extends HBoxContainer
## Die Werkzeugleiste des Gebäude-Editors: „Auswahl“ wählt und verschiebt, die übrigen malen mit gedrückter
## linker Maustaste über mehrere Felder. Tasten 1 bis 5 in der Reihenfolge der Leiste.

signal gewechselt(werkzeug: String)

const WERKZEUGE := ["auswahl", "wand", "boden", "tuer", "loeschen"]

var aktiv := "auswahl"
var knoepfe := {}


func _init() -> void:
	var gruppe := ButtonGroup.new()
	for nr in WERKZEUGE.size():
		var id: String = WERKZEUGE[nr]
		var b := Button.new()
		b.text = Texte.t("editor.werkzeug_%s" % id)
		b.tooltip_text = "%s (%d)" % [Texte.t("editor.tipp_werkzeug_%s" % id), nr + 1]
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = id == aktiv
		b.toggled.connect(func(an: bool) -> void:
			UI.markiere(b, an)
			if an:
				aktiv = id
				gewechselt.emit(id))
		UI.markiere(b, id == aktiv)
		knoepfe[id] = b
		add_child(b)


func waehle(id: String) -> void:
	knoepfe[id].button_pressed = true


## Kein Werkzeug ist aktiv, solange eine Kachel der Leiste gewählt ist.
func pause() -> void:
	aktiv = ""
	for id in knoepfe:
		knoepfe[id].set_pressed_no_signal(false)
		UI.markiere(knoepfe[id], false)


## Was das Werkzeug auf einem Feld tut: {kind, param, name, material}. Leer, wenn es dort nichts zu tun gibt.
## zeichen ist das Bauteil auf dem Feld, beute sagt, ob dort ein Gegenstand liegt.
static func befehl(werkzeug: String, zeichen: String, beute: bool) -> Dictionary:
	match werkzeug:
		"wand":
			if zeichen == "." or zeichen == "o":
				return {"kind": "zeichen", "param": "W", "name": Texte.t("editor.aktion_wand")}
		"boden":
			if zeichen == "o" or zeichen == "W":
				return {"kind": "zeichen", "param": ".", "name": Texte.t("editor.aktion_boden")}
		"tuer":
			if zeichen == "W":
				return {"kind": "zeichen", "param": "D", "name": Texte.t("editor.werkzeug_tuer"), "material": "holz"}
		"loeschen":
			return _loeschen(zeichen, beute)
	return {}


## Entfernt das Oberste: erst den Gegenstand, dann Möbel oder Treppe, dann Wand, Tür oder Fenster.
static func _loeschen(zeichen: String, beute: bool) -> Dictionary:
	if beute:
		return {"kind": "beute_entfernen", "param": "", "name": Texte.t("editor.aktion_beute_entfernen")}
	if zeichen in GebaeudeMoebel.CODES + GebaeudeMoebel.BEDIENSTELLEN:
		return {"kind": "moebel_entfernen", "param": "", "name": Texte.t("editor.aktion_moebel_entfernen")}
	if zeichen == "T":
		return {"kind": "treppe_entfernen", "param": "", "name": Texte.t("editor.aktion_treppe_entfernen")}
	if zeichen in ["W", "D", "F"]:
		return {"kind": "zeichen", "param": ".", "name": Texte.t("editor.aktion_boden")}
	return {}
