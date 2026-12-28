extends Control
## Hehler: die Beute aus der Tasche wird Stück für Stück verkauft. Jeder Hehler zahlt andere Sätze (GameData.HEHLER).
## args.id = Hehler-ID (bar, kunst, gold). Wird über die Stadtkarte geöffnet.

var main
var args: Dictionary = {}
var _id := "bar"
var _handel: Handel


func _ready() -> void:
	_id = str(args.get("id", "bar"))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.backdrop())
	var base := ColorRect.new()
	base.color = Color(0.06, 0.08, 0.11)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	# Ladenbild über die ganze Höhe, gedämpft: die Liste liegt davor (wie bei den Läden). Ohne eigenes Bild das Porträt der Hehlerin.
	var bild_path := "res://assets/art/hehler_%s.webp" % _id
	if not ResourceLoader.exists(bild_path):
		bild_path = "res://assets/portraits/hehlerin.png"
	if ResourceLoader.exists(bild_path):
		var bg := UI.backdrop(bild_path)
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED  # ganzes Bild sichtbar, ohne Ausschnitt und ohne Verzerrung
		bg.modulate = Color(1, 1, 1, 0.4)
		add_child(bg)
		var shade := ColorRect.new()  # dunkle Schicht: die Texte bleiben lesbar
		shade.color = Color(0.05, 0.06, 0.09, 0.5)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.margin(root, 14))
	root.add_child(Navigation.leiste(main, "stadt"))

	var titel := VBoxContainer.new()
	titel.add_child(UI.label(Texte.t("hehler." + _id), 22, Color(0.97, 0.82, 0.42)))
	root.add_child(titel)

	_handel = Handel.new()
	root.add_child(_handel)
	var knoepfe := HBoxContainer.new()
	knoepfe.add_theme_constant_override("separation", 10)
	knoepfe.add_child(UI.button(Texte.t("hehler.alles"), _on_alles, 220))
	knoepfe.add_child(UI.button(Texte.t("hehler.zurueck"), func() -> void: main.go("town"), 220))
	root.add_child(knoepfe)
	_fill()


## Anteile in Prozent (Kunst, Schmuck, Metall, Bargeld) für den Hinweis
func _satz() -> Array:
	var h: Dictionary = GameData.HEHLER[_id]
	var out: Array = []
	for kat in ["kunst", "schmuck", "metall", "bargeld"]:
		out.append("%d %%" % int(round(float(h.kat.get(kat, h.satz)) * 100.0)))
	return out


## Links, was der Hehler zahlt (er verkauft nichts), rechts die Beute aus der Tasche.
func _fill() -> void:
	var angebot := VBoxContainer.new()
	angebot.add_theme_constant_override("separation", 8)
	angebot.add_child(UI.label(Texte.t("hehler.%s.info" % _id), 15, Color(0.92, 0.92, 0.95), true))
	angebot.add_child(UI.label(Texte.t("hehler.satz") % _satz(), 14, Color(0.7, 0.78, 0.9), true))
	angebot.add_child(UI.label(Texte.t("hehler.besuch"), 13, Color(0.6, 0.85, 1.0), true))
	var waren: Array = []
	for i in range(Game.beute.size()):
		waren.append(_ware(i))
	if waren.is_empty():
		angebot.add_child(UI.label(Texte.t("hehler.leer"), 16, Color(0.97, 0.85, 0.55), true))
	_handel.zeige({"titel": Texte.t("handel.angebot"), "waren": [], "hinweis": angebot}, {"titel": Texte.t("handel.besitz"), "waren": waren})


func _ware(i: int) -> Dictionary:
	var stueck: Dictionary = Game.beute[i]
	var name := Texte.t(str(stueck.key))
	var betrag := GameData.auszahlung([[int(stueck.value), str(stueck.kat)]], _id)
	return {"id": str(i), "name": name, "zeile": Texte.t("handel.erloes") % GameData.geld(betrag), "bild": _bild(str(stueck.key)),
		"info": Texte.t("handel.wert") % GameData.geld(int(stueck.value)),
		"aktionen": [{"text": Texte.t("handel.verkaufen"), "tun": _on_verkaufen.bind(i), "frage": Texte.t("handel.frage_verkauf") % [name, GameData.geld(betrag)]}]}


func _bild(name_key: String) -> String:
	for id in GameData.ITEMS:
		if str(GameData.ITEMS[id].name) == name_key:
			return "res://assets/icons/loot/%s.png" % id
	return ""


func _on_verkaufen(i: int) -> void:
	var name := Texte.t(str(Game.beute[i].key))
	var betrag := Game.verkaufe(i, _id)
	_handel.melde(Texte.t("handel.verkauft") % [name, GameData.geld(betrag), GameData.geld(Game.money)])
	_fill()


## Alles auf einmal, mit einer einzigen Rückfrage.
func _on_alles() -> void:
	if Game.beute.is_empty():
		return
	var summe := 0
	for stueck in Game.beute:
		summe += GameData.auszahlung([[int(stueck.value), str(stueck.kat)]], _id)
	_handel.frage(Texte.t("handel.frage_alles") % [Game.beute.size(), GameData.geld(summe)], _verkaufe_alles)


func _verkaufe_alles() -> void:
	var stuecke := Game.beute.size()
	var summe := 0
	for i in range(stuecke - 1, -1, -1):
		summe += Game.verkaufe(i, _id)
	_handel.melde(Texte.t("handel.verkauft") % [Texte.t("handel.stuecke") % stuecke, GameData.geld(summe), GameData.geld(Game.money)])
	_fill()
