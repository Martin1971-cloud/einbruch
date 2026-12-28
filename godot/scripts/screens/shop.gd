extends Control
## Laden (Werkzeug, Kleidung), Autohaus und Verleih im gemeinsamen Handelsfenster. Wird über die Stadtkarte geöffnet.
## kind = "laden", "autohaus" oder "verleih" (wird über args von main.go übergeben).

var main
var args: Dictionary = {}
var kind := "laden"
var _handel: Handel
var _eben := {}  # bei diesem Besuch gekauft: id -> Wagen, der vorher gewählt war


func _ready() -> void:
	kind = str(args.get("kind", "laden"))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.backdrop())
	# Ladenbild über die ganze Fläche, gedämpft: die Auswahl liegt davor
	var base := ColorRect.new()
	base.color = Color(0.06, 0.08, 0.11)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	var pic_path := "res://assets/art/shop_werkzeug.jpg" if kind == "laden" else ("res://assets/art/shop_autoverleih.jpg" if kind == "verleih" else "res://assets/art/shop_autohaus.jpg")
	if ResourceLoader.exists(pic_path):
		var bg := UI.backdrop(pic_path)
		bg.modulate = Color(1, 1, 1, 0.4)
		add_child(bg)
		var shade := ColorRect.new()   # dunkle Schicht: die Texte bleiben lesbar
		shade.color = Color(0.05, 0.06, 0.09, 0.5)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.margin(root, 14))
	root.add_child(Navigation.leiste(main, "stadt"))
	var title := Texte.t("shop.titel_laden") if kind == "laden" else (Texte.t("shop.titel_verleih") if kind == "verleih" else Texte.t("shop.titel_autohaus"))
	root.add_child(UI.label(title, 22, Color(0.97, 0.82, 0.42)))
	_handel = Handel.new()
	root.add_child(_handel)
	_build()


func _build() -> void:
	var waren: Array = []
	var besitz: Array = []
	if kind == "laden":
		_werkzeuge(waren, besitz)
		_kleidung(waren, besitz)
	elif kind == "verleih":
		_leihwagen(waren, besitz)
	else:
		_wagen(waren, besitz)
	_handel.zeige({"titel": Texte.t("handel.angebot"), "waren": waren}, {"titel": Texte.t("handel.besitz"), "waren": besitz})


# ---------------------------------------------------------------- Waren

## Alphabetisch nach dem angezeigten Namen.
func _sortiert(tabelle: Dictionary) -> Array:
	var ids: Array = tabelle.keys()
	ids.erase("none")
	ids.sort_custom(func(x, y): return Texte.t(tabelle[x].name) < Texte.t(tabelle[y].name))
	return ids


## Ein Stück, das noch beim Händler steht.
func _angebot(id: String, name_key: String, preis: int, stufe: int, kaufen: Callable) -> Dictionary:
	return {"id": id, "name": Texte.t(name_key), "zeile": Texte.t("handel.preis") % _fmt(preis),
		"sperre": _sperr_text(stufe) if stufe > Game.stage() else "",
		"aktionen": [{"text": Texte.t("handel.kaufen"), "tun": kaufen, "aus": Game.money < preis}]}


## Ein Stück, das dir gehört.
func _eigenes(id: String, name_key: String, preis: int, verkaufen: Callable) -> Dictionary:
	var erloes := _erloes(id, preis)
	var zeile := Texte.t("handel.erloes") % _fmt(erloes)
	if _eben.has(id):
		zeile += "\n" + Texte.t("handel.eben_gekauft")
	return {"id": id, "name": Texte.t(name_key), "zeile": zeile,
		"aktionen": [{"text": Texte.t("handel.verkaufen"), "tun": verkaufen, "frage": Texte.t("handel.frage_verkauf") % [Texte.t(name_key), _fmt(erloes)]}]}


## Wer sich verklickt hat, bekommt noch im selben Besuch den vollen Preis zurück, sonst die Hälfte.
func _erloes(id: String, preis: int) -> int:
	return preis if _eben.has(id) else GameData.rueckkauf(preis)


func _werkzeuge(waren: Array, besitz: Array) -> void:
	for tid in _sortiert(GameData.TOOLS):
		var t: Dictionary = GameData.TOOLS[tid]
		var ware: Dictionary
		if Game.tools_owned.has(tid):
			ware = _eigenes(tid, t.name, int(t.price), sell_tool.bind(tid))
			besitz.append(ware)
		else:
			ware = _angebot(tid, t.name, int(t.price), int(t.get("stufe", 0)), buy_tool.bind(tid))
			waren.append(ware)
		ware.gruppe = Texte.t("handel.werkzeug")
		ware.bild = "res://assets/icons/handel/%s.svg" % tid
		ware.info = "%s\n%s\n%s" % [_use_text(t), Texte.t("shop.tool_tip") % [t.time, t.noise, t.evidence, t.max], Texte.t("shop.tool_tip_skill")]


func _kleidung(waren: Array, besitz: Array) -> void:
	for gid in _sortiert(GameData.GEAR):
		var g: Dictionary = GameData.GEAR[gid]
		var ware: Dictionary
		if Game.gear_owned.has(gid):
			ware = _eigenes(gid, g.name, int(g.price), sell_gear.bind(gid))
			besitz.append(ware)
		else:
			ware = _angebot(gid, g.name, int(g.price), 0, buy_gear.bind(gid))
			waren.append(ware)
		ware.gruppe = Texte.t("handel.kleidung")
		ware.bild = "res://assets/icons/handel/%s.svg" % gid
		ware.info = Texte.t("handel.kleidung_info") % [int(round(g.ev * 100.0)), int(round(g.noise * 100.0)), int(round(g.vis * 100.0))]


## Autohaus: kaufen und verkaufen; bei den eigenen Wagen wird auch gewählt, welcher fährt.
func _wagen(waren: Array, besitz: Array) -> void:
	for cid in GameData.CARS:
		if cid == "limo":
			continue  # der Leihwagen wird im Autoverleih gemietet
		var c: Dictionary = GameData.CARS[cid]
		var ware: Dictionary
		if Game.cars_owned.has(cid):
			ware = _eigenes(cid, c.name, int(c.price), sell_car.bind(cid))
			var gewaehlt: bool = Game.car_id == cid
			ware.aktionen.push_front({"text": Texte.t("shop.gewaehlt" if gewaehlt else "shop.nehmen"), "tun": choose_car.bind(cid), "aus": gewaehlt})
			if gewaehlt:
				ware.zeile += "\n✓ " + Texte.t("shop.gewaehlt")
			besitz.append(ware)
		else:
			ware = _angebot(cid, c.name, int(c.price), int(c.get("stufe", 0)), buy_car.bind(cid))
			waren.append(ware)
		ware.bild = str(c.get("bild", ""))
		ware.info = "%s\n%s" % [Texte.t(str(c.info)), Game.auffaelligkeit_anzeige(cid)]


## Autoverleih: Leihwagen mieten oder den Mietvertrag kündigen. Gemietet wird nur, nichts verkauft.
func _leihwagen(waren: Array, besitz: Array) -> void:
	var leih: Dictionary = GameData.CARS.limo
	var info := "%s\n%s\n%s" % [Texte.t("shop.verleih_kopf"), Texte.t(str(leih.info)), Game.auffaelligkeit_anzeige("limo")]
	if Game.car_id != "" and Game.car_id != "limo":
		info += "\n" + Texte.t("shop.verleih_anderes") % Texte.t(GameData.CARS[Game.car_id].name)
	var ware := {"id": "limo", "name": Texte.t(leih.name), "zeile": Texte.t("shop.miete") % _fmt(int(leih.rent)), "bild": str(leih.bild), "info": info}
	if Game.car_id == "limo":
		ware.aktionen = [{"text": Texte.t("shop.verleih_kuendigen"), "tun": verleih_kuendigen}]
		besitz.append(ware)
	else:
		ware.aktionen = [{"text": Texte.t("shop.verleih_mieten"), "tun": verleih_mieten}]
		waren.append(ware)


# ---------------------------------------------------------------- Handel

## Kauft ein Stück, wenn es frei und bezahlbar ist. Liefert true, wenn das Geld geflossen ist.
func _bezahle(name_key: String, preis: int, stufe: int) -> bool:
	if stufe > Game.stage():
		_handel.melde(_nicht_zu_haben(name_key, stufe))
		return false
	if Game.money < preis:
		_handel.melde(Texte.t("shop.zu_wenig") % Texte.t(name_key))
		return false
	Game.money -= preis
	_handel.melde(Texte.t("handel.gekauft") % [Texte.t(name_key), _fmt(preis), _fmt(Game.money)])
	return true


func _erhalte(name_key: String, betrag: int) -> void:
	Game.money += betrag
	_handel.melde(Texte.t("handel.verkauft") % [Texte.t(name_key), _fmt(betrag), _fmt(Game.money)])


func buy_tool(tid: String) -> void:
	var t: Dictionary = GameData.TOOLS[tid]
	if not Game.tools_owned.has(tid) and _bezahle(t.name, int(t.price), int(t.get("stufe", 0))):
		Game.tools_owned[tid] = true
		_eben[tid] = ""
	_build()


func sell_tool(tid: String) -> void:
	if Game.tools_owned.erase(tid):
		_erhalte(GameData.TOOLS[tid].name, _erloes(tid, int(GameData.TOOLS[tid].price)))
		_eben.erase(tid)
	_build()


func buy_gear(gid: String) -> void:
	var g: Dictionary = GameData.GEAR[gid]
	if not Game.gear_owned.has(gid) and _bezahle(g.name, int(g.price), 0):
		Game.gear_owned[gid] = true
		_eben[gid] = ""
	_build()


func sell_gear(gid: String) -> void:
	if Game.gear_owned.erase(gid):
		_erhalte(GameData.GEAR[gid].name, _erloes(gid, int(GameData.GEAR[gid].price)))
		_eben.erase(gid)
	_build()


## Fahrzeug kaufen; danach ist es der gewählte Wagen.
func buy_car(cid: String) -> void:
	var c: Dictionary = GameData.CARS[cid]
	if not Game.cars_owned.has(cid) and _bezahle(c.name, int(c.price), int(c.get("stufe", 0))):
		Game.cars_owned[cid] = true
		_eben[cid] = Game.car_id
		Game.car_id = cid
	_build()


## Gekauften Wagen verkaufen. Ist er gewählt, ist danach kein Wagen gewählt.
func sell_car(cid: String) -> void:
	if cid == "limo" or not Game.cars_owned.has(cid):
		return
	var betrag := _erloes(cid, int(GameData.CARS[cid].price))
	Game.cars_owned.erase(cid)
	if Game.car_id == cid:
		# Ein zurückgenommener Kauf stellt auch die alte Wahl wieder her
		var vorher := str(_eben.get(cid, ""))
		Game.car_id = vorher if vorher == "limo" or Game.cars_owned.has(vorher) else ""
	_eben.erase(cid)
	_erhalte(GameData.CARS[cid].name, betrag)
	_build()


## Fahrzeug wählen: ein gekaufter Wagen (der Leihwagen wird im Autoverleih gemietet).
func choose_car(cid: String) -> void:
	if cid != "limo" and not Game.cars_owned.has(cid):
		_handel.melde(Texte.t("shop.nicht_dein"))
		return
	Game.car_id = cid
	_handel.melde(Texte.t("shop.car_gewaehlt") % Texte.t(GameData.CARS[cid].name))
	_build()


func verleih_mieten() -> void:
	Game.car_id = "limo"
	_handel.melde(Texte.t("shop.verleih_gemietet_msg"))
	_build()


func verleih_kuendigen() -> void:
	Game.car_id = ""
	_handel.melde(Texte.t("shop.verleih_gekuendigt"))
	_build()


# ---------------------------------------------------------------- Texte

## Sperrtext eines Werkzeugs oder Wagens. Ohne Hinweis (kein auswählbares Gebäude für die Stufe) nur „gesperrt“.
func _sperr_text(stufe: int) -> String:
	var hinweis := GameData.stufe_hint(stufe)
	return Texte.t("shop.gesperrt_zeile") % hinweis if hinweis != "" else Texte.t("shop.gesperrt")


func _nicht_zu_haben(name_key: String, stufe: int) -> String:
	var hinweis := GameData.stufe_hint(stufe)
	if hinweis == "":
		return Texte.t("shop.nicht_zu_haben") % Texte.t(name_key)
	return Texte.t("shop.nicht_zu_haben_hinweis") % [Texte.t(name_key), hinweis]


func _use_text(t: Dictionary) -> String:
	if str(t.get("ability", "")) == "":
		return Texte.t("shop.jeder")
	return Texte.t("shop.ab_prozent") % [Texte.t(GameData.TOOL_SKILL_KEY.get(t.type, "skill.technik")), int(t.min)]


func _fmt(n: int) -> String:
	return GameData.geld(n)
