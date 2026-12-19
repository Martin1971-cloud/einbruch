extends Control
## Hehler: die Beute aus der Tasche wird Stück für Stück verkauft. Jeder Hehler zahlt andere Sätze (GameData.HEHLER).
## args.id = Hehler-ID (bar, kunst, gold). Wird über die Stadtkarte geöffnet.

var main
var args: Dictionary = {}
var _id := "bar"
var _money: Label
var _msg: Label
var _liste: VBoxContainer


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
	titel.add_child(UI.label(Texte.t("hehler.%s.info" % _id), 15, Color(0.92, 0.92, 0.95), true))
	titel.add_child(UI.label(Texte.t("hehler.satz") % _satz(), 14, Color(0.7, 0.78, 0.9)))
	titel.add_child(UI.label(Texte.t("hehler.besuch"), 13, Color(0.6, 0.85, 1.0)))
	root.add_child(titel)

	_money = UI.label("", 16, Color(0.95, 0.85, 0.5))
	root.add_child(_money)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 6)
	root.add_child(_liste)
	_msg = UI.label("", 14, Color(0.85, 0.95, 0.75))
	root.add_child(_msg)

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


func _fill() -> void:
	for c in _liste.get_children():
		c.queue_free()
	_money.text = Texte.t("stadt.geld") % GameData.geld(Game.money)
	if Game.beute.is_empty():
		_liste.add_child(UI.label(Texte.t("hehler.leer"), 16, Color(0.92, 0.92, 0.95)))
		return
	# Tabelle wie beim Werkzeughändler: Gegenstand, Wert, Angebot, Verkauf
	var tabelle := GridContainer.new()
	tabelle.columns = 4
	tabelle.add_theme_constant_override("h_separation", 22)
	tabelle.add_theme_constant_override("v_separation", 8)
	for kopf in [Texte.t("hehler.spalte_gegenstand"), Texte.t("hehler.spalte_wert"), Texte.t("hehler.spalte_angebot"), ""]:
		tabelle.add_child(UI.label(kopf, 13, Color(0.7, 0.78, 0.9)))
	for i in range(Game.beute.size()):
		var stueck: Dictionary = Game.beute[i]
		var betrag := GameData.auszahlung([[int(stueck.value), str(stueck.kat)]], _id)
		var name_lbl := UI.label(Texte.t(str(stueck.key)), 16)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabelle.add_child(name_lbl)
		tabelle.add_child(UI.label(GameData.geld(int(stueck.value)), 16, Color(0.92, 0.92, 0.95)))
		tabelle.add_child(UI.label(GameData.geld(betrag), 16, Color(0.97, 0.85, 0.55)))
		tabelle.add_child(UI.button(Texte.t("hehler.verkaufen"), _on_verkaufen.bind(i), 150))
	var karte := PanelContainer.new()
	karte.add_child(UI.margin(tabelle, 12))
	_liste.add_child(karte)


func _on_verkaufen(i: int) -> void:
	var betrag := Game.verkaufe(i, _id)
	_msg.text = Texte.t("hehler.verkauft") % GameData.geld(betrag)
	_fill()


func _on_alles() -> void:
	var summe := 0
	for i in range(Game.beute.size() - 1, -1, -1):
		summe += Game.verkaufe(i, _id)
	_msg.text = Texte.t("hehler.verkauft") % GameData.geld(summe)
	_fill()
