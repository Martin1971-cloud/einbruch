extends SceneTree
## Durchlauf nur mit der Maus: echte Mausereignisse auf Schaltflächen, Stadtkarte, Grundriss und Menü.
## Aufruf: xvfb-run ... --script res://tests/mausdurchlauf.gd            (Deutsch)
##         xvfb-run ... --script res://tests/mausdurchlauf.gd -- en     (Englisch, Ordner en/)
## Bilder: Godot-Benutzerordner unter mausdurchlauf/. Die Ausgabe nennt jeden Schritt.
const OUT := "user://mausdurchlauf/"
var _f := 0
var _next := 2
var _schritte: Array = []   # Ablauf: je Schritt ein Name und ein Aufruf
var _s := 0
var _en := false
var _main: Node
var _G: Node
var _plan: Array = []       # Planungsschritte: [Zelle, Auswahlbedingung, Nachgehen]
var _warte := 0
var _plan_laeuft := false
var _menue_soll := -1     # Eintrag, den der letzte Menüklick treffen soll
var _menue_id := -1       # Eintrag, den das Menü tatsächlich gemeldet hat
var _versuche := 0
var _fehler := 0            # Prüfungen, die nicht stimmen (Exit-Code)
var _letzter_s := -1       # letzter Schritt, der vorangekommen ist
var _letzter_f := 0        # Bildnummer, bei der er vorangekommen ist
const MAX_WARTEN := 4000   # Bilder ohne Fortschritt, dann Abbruch mit Meldung


func _snap(name: String) -> void:
	var ordner := ProjectSettings.globalize_path(OUT + ("en/" if _en else ""))
	DirAccess.make_dir_recursive_absolute(ordner)
	root.get_texture().get_image().save_png(ordner + "/" + name + ".png")
	print("Bild: %s" % name)


## Alle sichtbaren Knoten einer Klasse unter n.
func _finde(n: Node, klasse: String, out: Array) -> void:
	if n.get_class() == klasse or (n.get_script() != null and n.get_script().get_global_name() == klasse):
		out.append(n)
	for c in n.get_children(true):
		_finde(c, klasse, out)


## Erste sichtbare Schaltfläche mit diesem Text (nr-te bei mehreren).
func _knopf(text: String, exakt := true, nr := 0) -> Button:
	var alle: Array = []
	_knoepfe(root, text, exakt, alle)
	return alle[nr] if nr < alle.size() else null


## Auszahlung auf der Ergebnisseite gegen den Sollwert: gleiche Hehler-Regel wie im Simulationstest
## (Kasse 6.000 € und Wertschrank 22.000 €, Wert in der Tasche). Der Text trägt Tausender-Punkte, daher nur Ziffern vergleichen.
func _auszahlung_pruefen() -> void:
	var soll := 28000
	var labels: Array = []
	_finde(root, "Label", labels)
	var ist := ""
	for l in labels:
		var t: String = (l as Label).text
		if t.begins_with("In der Tasche:") and (l as Label).is_visible_in_tree():
			ist = t
	var ziffern := ""
	for z in ist.get_slice("Wert ", 1):
		if z.is_valid_int():
			ziffern += z
	if ziffern == str(soll):
		print("  ok   Wert in der Tasche %s € gleich Sollwert %d €" % [ziffern, soll])
	else:
		_fehler += 1
		print("  FAIL Wert in der Tasche „%s“ gegen Sollwert %d €" % [ist, soll])


## Sichtbare Schaltfläche, deren Text mit dem Anfang beginnt (Auswahl im Fenster „Mit welchem Plan ausführen?“).
func _klick_knopf_beginnt(anfang: String) -> bool:
	var alle: Array = []
	_knoepfe_beginnt(root, anfang, alle)
	if alle.is_empty():
		print("  NICHT GEFUNDEN: „%s…“" % anfang)
		return false
	(alle[0] as Button).pressed.emit()
	print("  Auswahl: %s" % (alle[0] as Button).text)
	return true


func _knoepfe_beginnt(n: Node, anfang: String, out: Array) -> void:
	if n is Button and (n as Button).is_visible_in_tree() and (n as Button).text.begins_with(anfang):
		out.append(n)
	for c in n.get_children(true):
		_knoepfe_beginnt(c, anfang, out)


## Knopf im Auswahlfenster (PopupPanel) mit diesem Textanfang, auch wenn das Fenster noch nicht als sichtbar gilt.
func _popup_knopf(anfang: String) -> Button:
	var pops: Array = []
	_finde(root, "PopupPanel", pops)
	for pop in pops:
		var alle: Array = []
		_finde(pop, "Button", alle)
		for b in alle:
			if (b as Button).text.begins_with(anfang):
				return b
	return null


func _knoepfe(n: Node, text: String, exakt: bool, out: Array) -> void:
	if n is Button and (n as Button).is_visible_in_tree():
		var t: String = (n as Button).text
		if (exakt and t == text) or (not exakt and t.contains(text)):
			out.append(n)
	for c in n.get_children(true):
		_knoepfe(c, text, exakt, out)


## Mausklick wie ein Benutzer: Bewegung, Taste nieder, Taste los.
func _maus(p_spiel: Vector2) -> void:
	# Die Position kommt aus dem Spielraum (1920×1080); Ereignisse brauchen Fensterkoordinaten
	var p: Vector2 = root.get_final_transform() * p_spiel
	var bewegung := InputEventMouseMotion.new()
	bewegung.position = p
	bewegung.global_position = p
	Input.parse_input_event(bewegung)
	var ev := InputEventMouseButton.new()
	ev.position = p
	ev.global_position = p
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	Input.parse_input_event(ev)
	var ev2 := ev.duplicate()
	ev2.pressed = false
	Input.parse_input_event(ev2)


## Die Namen in der Zeitleiste sind gezeichnet, keine Knöpfe: angeklickt wird die Zeile der Person.
func _klick_zeitleiste(name: String) -> bool:
	var leisten: Array = []
	_finde(root, "Gantt", leisten)
	for g in leisten:
		if g is Gantt and g.is_visible_in_tree():
			for i in g.crew.size():
				if g.crew[i].name.ends_with(name):
					_maus(g.get_global_position() + Vector2(60, g._row_y(i) + g._rh() * 0.5))
					print("  Klick: %s (Zeitleiste)" % name)
					return true
	print("  NICHT GEFUNDEN: „%s“" % name)
	return false


## Klick auf eine Schaltfläche, Text aus dem Schlüssel (Deutsch und Englisch).
func _klick_key(key: String, exakt := true, nr := 0) -> bool:
	return _klick_text(Texte.t(key), exakt, nr)


func _klick_text(text: String, exakt := true, nr := 0) -> bool:
	var b := _knopf(text, exakt, nr)
	if b == null:
		print("  NICHT GEFUNDEN: „%s“" % text)
		return false
	_maus(b.get_global_rect().get_center())
	print("  Klick: %s" % text)
	return true


## Auswahl in einem offenen Auswahlfenster. Der Knopf wird direkt ausgelöst: Klicks auf Fenster ohne eigenes Fenster
## treffen in dieser Testumgebung nicht zuverlässig (das Fenster schließt sich beim ersten Klick daneben).
func _klick_im_dialog(text: String) -> bool:
	var pops: Array = []
	_finde(root, "PopupPanel", pops)
	for pop in pops:
		var alle: Array = []
		_knoepfe(pop, text, true, alle)
		if not alle.is_empty():
			(alle[0] as Button).pressed.emit()
			print("  Auswahl im Dialog: %s" % text)
			return true
	print("  NICHT GEFUNDEN im Dialog: „%s“" % text)
	return false


## Hinweis-Auswahl beim ersten Start: das Fenster hat in dieser Testumgebung keine sichtbaren Knöpfe,
## deshalb löst der Test die Aktion des Fensters direkt aus (wie der Knopf „Ohne Hinweise“).
func _hilfe_ohne() -> bool:
	var fenster: Array = []
	_finde(root, "ConfirmationDialog", fenster)
	for f in fenster:
		if (f as Window).title == Texte.t("slots.hilfe_titel"):
			(f as ConfirmationDialog).custom_action.emit("ohne")
			print("  Hinweise: ohne")
			return true
	print("  NICHT GEFUNDEN: Hinweis-Fenster")
	return false


func _popup_klick(anfang: String) -> bool:
	var b := _popup_knopf(anfang)
	if b == null:
		print("  NICHT GEFUNDEN im Auswahlfenster: „%s…“" % anfang)
		return false
	b.pressed.emit()
	print("  Auswahl im Fenster: %s" % b.text)
	return true


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "en":
		_en = true
		Texte.sprache = "en"
	_G = root.get_node("/root/Game")
	_G.reset()
	_G.money = 30000  # Beispielteam kostet mehr als das Startkapital
	_G.delete_slot(3)   # Platz 3 leeren: Stände aus früheren Läufen würden überschrieben
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	print("Ordner: %s" % ProjectSettings.globalize_path(OUT))
	_schritte = [
		["Titel", func(): _snap("01_titel"); _klick_key("menue.neu")],
		["Platz wählen", func(): _snap("02_platz"); _klick_key("slots.neu_hier", true, 2)],
		["Hinweise: ohne", func(): _hilfe_ohne()],
		["Stadt", func(): _snap("03_stadt"); _klick_key("stadt.umsehen")],
		["Stadt: zweites Umsehen", func(): _snap("04_stadt_umgesehen"); _klick_key("stadt.umsehen")],
		["Werkzeugladen", func(): _snap("05_stadt_zweimal"); _pin_klick("laden")],
		["Laden: Dietrich-Set kaufen", func(): _snap("06_laden"); _klick_key("werkzeug.lockpick.name", false); _klick_key("handel.kaufen")],
		["Laden verlassen", func(): _snap("07_laden_gekauft"); _klick_key("nav.stadt")],
		["Autoverleih", func(): _pin_klick("autoverleih")],
		["Leihwagen mieten", func(): _snap("07b_verleih"); _klick_key("shop.verleih_mieten")],
		["Verleih verlassen", func(): _klick_key("nav.stadt")],
		["Kiosk wählen", func(): _pin_klick("kiosk")],
		["Am Kiosk umsehen", func(): _klick_text("Umsehen", false)],
		["Organisation", func(): _snap("08_stadt_nach_laden"); _klick_key("nav.organisation")],
		["Otto wählen", func(): _snap("09_organisation"); _klick_person("Otto Brenner")],
		["Otto als Einbrecher", func(): _snap("10_organisation_otto"); _klick_auch_einbrechen()],
		["Team bestätigen", func(): _snap("11_organisation_team"); _klick_key("org.bestaetigen")],
		["Planung: Person wählen", func(): _snap("12_planung_leer"); _klick_zeitleiste("Otto Brenner")],
		["Grundriss: Alles", func(): _klick_key("grid.alles")],
		["Plan bauen", func(): _plan_einrichten()],
		["Planung: Vorschau", func(): _snap("13_planung_fertig")],
		["Speichern/Laden öffnen", func(): _klick_key("plan.ablage")],
		["Planung speichern", func(): _klick_key("plan.speichern")],
		["Ausführung starten", func(): _snap("14_planung_vor_start"); _klick_key("plan.ausfuehren")],
		["Auswahl abwarten", null],
		["Gespeicherte Planung wählen", func(): _popup_klick(Texte.t("plan.planung_nr") % 1 + "  —")],
		["Ausführung läuft", func(): _snap("15_ausfuehrung_start")],
		["Ausführung Mitte", func(): _snap("16_ausfuehrung_mitte")],
		["Ausführung abwarten", func(): _warten_ende()],
		["Auswertung", func(): _snap("17_ausfuehrung_ende"); _klick_key("ausf.auswertung")],
		["Auszahlung prüfen", func(): _auszahlung_pruefen()],
		["Auswertung: zurück", func(): _snap("18_auswertung"); _klick_key("nav.stadt")],
		["Tagebuch", func(): _snap("19_stadt_nach_einbruch"); _klick_key("nav.journal")],
		["Lexikon", func(): _snap("20_tagebuch"); _klick_key("nav.lexikon")],
		["Optionen", func(): _snap("21_lexikon"); _klick_key("nav.optionen")],
		["Ende", func(): _snap("22_optionen")],
	]


## Die Auswahl-Schaltfläche einer Person (Text beginnt mit ☐ oder ☑) anklicken.
func _klick_person(name: String) -> bool:
	var kandidaten: Array = []
	_finde(root, "Button", kandidaten)
	for b in kandidaten:
		var t := str(b.text)
		if (t.begins_with("☐") or t.begins_with("☑")) and t.contains(name) and b.is_visible_in_tree():
			_maus(b.get_global_rect().get_center())
			print("  Klick: Auswahl %s (%s)" % [name, t.left(12)])
			return true
	print("  KEINE AUSWAHL bei %s" % name)
	return false


## „auch einbrechen“ anklicken, aber nur einen aktiven (nicht deaktivierten) Schalter.
func _klick_auch_einbrechen() -> bool:
	var kandidaten: Array = []
	_finde(root, "Button", kandidaten)
	for b in kandidaten:
		if str(b.text).contains(Texte.t("org.auch_einbrechen")) and not b.disabled and b.is_visible_in_tree():
			_maus(b.get_global_rect().get_center())
			print("  Klick: auch einbrechen")
			return true
	print("  KEIN AKTIVER SCHALTER: auch einbrechen")
	return false


func _pin_klick(id: String) -> void:
	var karten: Array = []
	_finde(root, "CityMap", karten)
	if karten.is_empty():
		print("  KEINE KARTE")
		return
	var karte = karten[0]
	for p in karte.pins:
		if p.id == id:
			var punkt: Vector2 = karte.get_global_transform() * karte._px(p.pos)
			_maus(punkt)
			print("  Klick: Pin %s" % p.name)
			return
	print("  KEIN PIN %s" % id)


## Planung: Schritte mit Feld und Auswahl. Steht die Person zu weit weg, geht sie zuerst daneben.
func _plan_einrichten() -> void:
	_plan_laeuft = true
	# Feldkoordinaten aus den Gebäudedaten des Kiosks
	_plan = [
		# Erst außen vor die Tür, dann entriegeln und öffnen, danach hinein (wie der Spieler es plant).
		# Felder aus den Gebäudedaten: Außen (8, 7), Tür (8, 6), Kasse (11, 2), Wertschrank (8, 1)
		[Vector2i(8, 7), func(a): return a.t == "MOVE", false],
		[Vector2i(8, 6), func(a): return a.t == "TOOL" and a.get("on", "") == "eingangstuer", true],
		[Vector2i(8, 6), func(a): return a.t == "OPEN", true],
		[Vector2i(8, 4), func(a): return a.t == "MOVE", false],
		[Vector2i(9, 2), func(a): return a.t == "MOVE", false],
		# Kasse: Dietrich, öffnen, nehmen. Das Menü zeigt nur Objekte auf dem angeklickten Feld
		[Vector2i(11, 2), func(a): return a.t == "TOOL" and a.get("on", "") == "kasse", true],
		[Vector2i(11, 2), func(a): return a.t == "OPEN", true],
		[Vector2i(11, 2), func(a): return a.t == "TAKE" and a.get("loot", "") == "kasse", true],
		[Vector2i(8, 2), func(a): return a.t == "MOVE", false],
		# Wertschrank: Dietrich, öffnen, nehmen
		[Vector2i(8, 1), func(a): return a.t == "TOOL" and a.get("on", "") == "safe", true],
		[Vector2i(8, 1), func(a): return a.t == "OPEN", true],
		[Vector2i(8, 1), func(a): return a.t == "TAKE" and a.get("loot", "") == "safe", true],
		[_wagen_feld(), func(a): return a.t == "BOARD", false],
	]


func _wagen_feld() -> Vector2i:
	var p = GameData.TARGETS[root.get_node("/root/Game").target_id].points.fluchtwagen
	return Vector2i(int(p[0]), int(p[1]))


func _in_planung() -> bool:
	var sc = _main.current
	return sc != null and sc.get_script() != null and str(sc.get_script().resource_path).ends_with("planner.gd")


func _zelle_pos(zelle: Vector2i) -> Vector2:
	if not _in_planung():
		return Vector2.ZERO
	var g = _main.current._grid
	# Das Raster berechnet seine Lage erst beim Layout; ohne diesen Aufruf landet der Klick auf dem falschen Feld
	g._layout()
	return g.get_global_transform() * g._c(zelle)


## Im geöffneten Menü den Eintrag wählen. Liefert "ok", "nachgehen" (Person geht zuerst daneben) oder "nichts".
func _menue_waehlen(pred: Callable) -> String:
	if not _in_planung():
		return "nichts"
	var pl = _main.current
	var eintraege: Array = pl._menu_entries
	for i in range(eintraege.size()):
		if pred.call(eintraege[i][1]) and not eintraege[i][1].is_empty() and bool(eintraege[i][2]):
			_menue_klick(i, eintraege[i][0])
			return "ok"
	for i in range(eintraege.size()):
		if str(eintraege[i][0]).contains("gehen (dann") or str(eintraege[i][0]).contains("neben") or str(eintraege[i][0]).contains("next to"):
			_menue_klick(i, eintraege[i][0])
			return "nachgehen"
	_snap("plan_nicht_im_menue_%d" % _f)
	print("  NICHT IM MENÜ: %s" % str(eintraege.map(func(e): return e[0])))
	return "nichts"


func _menue_klick(i: int, text: String) -> void:
	if not _in_planung():
		return
	var m: PopupMenu = _main.current._menu
	if not m.id_pressed.is_connected(_merke_menue_id):
		m.id_pressed.connect(_merke_menue_id)
	_menue_id = -1
	_menue_soll = i
	_maus(_menue_eintrag_pos(m, i))
	print("  Menü: %s" % text)


func _merke_menue_id(id: int) -> void:
	_menue_id = id


func _menue_eintrag_pos(m: PopupMenu, i: int) -> Vector2:
	# Jede Zeile ist so hoch wie ihre Schrift oder ihr Symbol, dazu der Zeilenabstand des Themes.
	var r := Rect2(Vector2(m.position), Vector2(m.size))
	var oben: float = r.position.y + m.get_theme_stylebox("panel").get_margin(SIDE_TOP)
	var font_h: float = m.get_theme_font("font").get_height(m.get_theme_font_size("font_size"))
	var abstand: float = m.get_theme_constant("v_separation")
	for k in range(i):
		oben += _zeilenhoehe(m, k, font_h) + abstand
	var mitte := oben + _zeilenhoehe(m, i, font_h) / 2.0
	return Vector2(r.position.x + r.size.x / 2.0, mitte)


func _zeilenhoehe(m: PopupMenu, k: int, font_h: float) -> float:
	var symbol := m.get_item_icon(k)
	return maxf(font_h, symbol.get_height() if symbol != null else 0.0)


func _menue_pruefen() -> void:
	# Prüft nach dem Klick, ob das Menü genau den gewünschten Eintrag gemeldet hat
	if _menue_soll < 0:
		return
	if _menue_id != _menue_soll:
		print("  FEHLER Menü: Klick hat Eintrag %d getroffen, erwartet war %d" % [_menue_id, _menue_soll])
		quit(1)
	_menue_soll = -1


func _warten_ende() -> void:
	# Hier nicht schrittweise: der Ablauf prüft in _process, ob die Ausführung fertig ist
	pass


func _process(_d: float) -> bool:
	_f += 1
	if _f == 2:
		_start()
		return false
	if _f < _next:
		return false
	# Wächter: kommt der Ablauf nicht voran, wird mit einer Meldung abgebrochen statt zu hängen
	if _s != _letzter_s:
		_letzter_s = _s
		_letzter_f = _f
	elif _f - _letzter_f > MAX_WARTEN:
		var wo: String = str(_schritte[_s][0]) if _s < _schritte.size() else "Ende"
		print("ZEITÜBERSCHREITUNG bei Schritt: %s (kein Fortschritt seit %d Bildern)" % [wo, MAX_WARTEN])
		_G.delete_slot(3)
		quit(1)
		return false
	# Planungsphase: Feld anklicken, Menü abwarten, Eintrag wählen, ggf. nachgehen und erneut versuchen
	if _plan_laeuft:
		_plan_schritt()
		return false
	if _s >= _schritte.size():
		print("Ende des Mausdurchlaufs. Geld: %d" % _G.money)
		_G.delete_slot(3)   # Teststand wieder entfernen
		quit(1 if _fehler > 0 else 0)
		return false
	var name: String = _schritte[_s][0]
	if name == "Auswahl abwarten":
		# Warten, bis das Fenster „Mit welchem Plan ausführen?“ mit seinen Knöpfen da ist
		var alle: Array = []
		if _popup_knopf(Texte.t("plan.planung_nr") % 1 + "  —") == null:
			_next = _f + 30
		else:
			_s += 1
		return false
	if name == "Ausführung abwarten":
		# Warten, bis der Knopf „Auswertung“ sichtbar ist (nach der Fluchtszene)
		if _knopf(Texte.t("ausf.auswertung")) != null:
			_s += 1
		else:
			_next = _f + 30
		return false
	print("Schritt: %s" % name)
	_schritte[_s][1].call()
	_s += 1
	_next = _f + 10
	return false


func _kurz(a: Dictionary) -> String:
	var ziel = a.get("cell", a.get("to", a.get("on", a.get("loot", ""))))
	if a.has("fine"):
		ziel = a.fine
	return "%s %s" % [a.t, str(ziel)]


## Ein Planungsschritt: Feld anklicken, Menü abwarten, Eintrag wählen. Die Planung ist fertig, wenn keine Schritte übrig sind.
## Sichtbare Warn-Dialoge (Planer) schließen, so wie der Spieler auf OK klickt.
func _schliesse_dialoge(n: Node) -> void:
	for c in n.get_children(true):
		if c is AcceptDialog and (c as AcceptDialog).visible:
			(c as AcceptDialog).hide()
		_schliesse_dialoge(c)


func _plan_schritt() -> void:
	_menue_pruefen()
	if not _in_planung():
		var sk = _main.current.get_script() if _main.current != null else null
		print("  Planung nicht offen (offen: %s), Planungsschritte werden übersprungen" % (str(sk.resource_path) if sk != null else str(_main.current)))
		_plan.clear()
	if _plan.is_empty():
		_plan_laeuft = false
		_next = _f + 8
		return
	if _warte == 0:
		# Während die Ansicht noch gleitet, verschieben sich die Felder: erst warten, dann die Position berechnen
		var gleitet: bool = _main.current._grid._tween != null and _main.current._grid._tween.is_running()
		if gleitet:
			_next = _f + 4
			return
		var schritt: Array = _plan[0]
		# Warnungen blockieren den Planer, wie beim Spieler: erst mit OK schließen
		_schliesse_dialoge(root)
		# Ein noch offenes Menü würde den Klick auf das nächste Feld verschlucken
		var pl = _main.current
		if pl._menu != null and pl._menu.visible:
			pl._menu.hide()
		_maus(_zelle_pos(schritt[0]))
		print("Plan: Feld %s" % str(schritt[0]))
		_warte = 1
		_next = _f + 6
		return
	var s: Array = _plan[0]
	var ergebnis := _menue_waehlen(s[1])
	_warte = 0
	_versuche += 1
	_next = _f + 14
	if ergebnis != "nachgehen" or _versuche >= 3:
		_plan.pop_front()
		_versuche = 0
	_next = _f + 8
