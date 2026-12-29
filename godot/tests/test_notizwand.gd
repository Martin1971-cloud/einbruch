extends SceneTree
## Ermittlung und Notizwand: jede Quelle deckt nur ihre Erkenntnisse auf, zu viel Beobachten erhöht die Fahndung,
## alte Spielstände werden übernommen, die Planung zeigt die Zettel und ihre Nummern im Grundriss.
## Aufruf: godot --headless --path . --script res://tests/test_notizwand.gd
var _fails := 0


func _check(ok: bool, name: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1


func _init() -> void:
	await process_frame
	var G = root.get_node("/root/Game")
	G.reset()
	_pruefe_quellen(G)
	_pruefe_argwohn(G)
	_pruefe_werte(G)
	_pruefe_keine_doppelung(G)
	_pruefe_alte_staende(G)
	await _pruefe_wand(G)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_quellen(G) -> void:
	G.setze_ermittlung("kiosk", 0)
	_check(G.intel_level("kiosk") == 0 and G.offen("kiosk").size() == GameData.ERKENNTNISSE.size(), "Am Anfang ist alles offen")
	var stunde: float = G.hour
	_check(G.beobachte("kiosk", "tag") and G.kennt("kiosk", "tag") and not G.kennt("kiosk", "nacht"), "Beobachten deckt genau die gefragte Erkenntnis auf")
	_check(G.hour == stunde + GameData.BEOBACHTEN_STUNDEN, "Beobachten kostet Zeit")
	_check(not G.beobachte("kiosk", "tag") and not G.beobachte("kiosk", "informant") and G.hour == stunde + GameData.BEOBACHTEN_STUNDEN, "Bekanntes und Insiderwissen kostet nichts und bringt nichts")
	var geld: int = G.money
	G.informant("kiosk")
	_check(G.kennt("kiosk", "informant") and G.intel_level("kiosk") == 2, "Der Informant liefert sein Wissen")
	_check(G.money == geld - int(GameData.TARGETS.kiosk.price_intel) and not G.kennt("kiosk", "nacht"), "Er kostet Geld und kennt die Wache nicht")
	for sprache in ["de", "en"]:
		var fragen: Array = GameData.ERKENNTNISSE.map(func(e): return Texte.TABELLE[sprache]["notiz.frage." + e])
		_check(fragen.size() == 3 and fragen.all(func(f): return fragen.count(f) == 1), "Je Weg genau eine Frage (%s)" % sprache)


func _pruefe_argwohn(G) -> void:
	G.setze_ermittlung("kuriositaet", 0)
	G.argwohn = {}
	G.heat = 0.0
	G.hour = 8.0
	G.beobachte("kuriositaet", "tag")
	_check(G.heat == 0.0 and not G.aufgefallen("kuriositaet"), "Einmal beobachten bleibt unbemerkt")
	G.beobachte("kuriositaet", "nacht")
	_check(G.aufgefallen("kuriositaet") and G.heat == GameData.ARGWOHN_FAHNDUNG, "Beim zweiten Mal steigt die Fahndung")
	G.advance_hours(24.0)
	_check(int(G.argwohn.kuriositaet) == GameData.ARGWOHN_GRENZE - GameData.ARGWOHN_ABBAU_PRO_TAG, "Mit jedem Tag sinkt der Argwohn")


func _pruefe_werte(G) -> void:
	G.setze_ermittlung("kiosk", 0)
	_check(GameData.loot_text(GameData.TARGETS.kiosk, G.wert_stufe("kiosk")) == "0 €", "Ohne beobachtete Beute steht 0 € da")
	G.beobachte("kiosk", "tag")
	_check(G.wert_stufe("kiosk") == 1 and GameData.loot_text(GameData.TARGETS.kiosk, 1) != "0 €", "Danach gibt es eine Spanne")
	_check(GameData.wert_text(400, 1) == "300 – 500 €", "Kleine Beträge werden nicht zu 0 € gerundet (%s)" % GameData.wert_text(400, 1))
	for id in ["kiosk", "kuriositaet", "kuriositaet2"]:
		for art in ["desc", "dialog"]:
			var text: String = Texte.t("ziel.%s.%s" % [id, art])
			_check(not (text.contains("Wache") or text.contains("Alarm")), "%s %s verrät nichts über Wache oder Alarm" % [id, art])


## Auf keinem Zettel steht eine Zeile zweimal, auch nicht nur anders geschrieben.
func _pruefe_keine_doppelung(G) -> void:
	for id in GameData.TARGETS:
		G.setze_ermittlung(id, 2)
		for erkenntnis in GameData.ERKENNTNISSE:
			var zeilen: Array = Array(load("res://scripts/ui/notizwand.gd").inhalt(GameData.TARGETS[id], erkenntnis).to_lower().split("\n")).map(func(z): return z.trim_suffix("."))
			_check(zeilen.all(func(z): return zeilen.count(z) == 1), "%s/%s ohne doppelte Zeile" % [id, erkenntnis])


func _pruefe_alte_staende(G) -> void:
	G.wissen = {}
	G._uebernimm_ermittlung({"intel": {"kiosk": 1}, "ermittlung_quelle": {"kiosk": {"look": 1, "inf": false}}})
	_check(G.kennt("kiosk", "tag") and not G.kennt("kiosk", "nacht"), "Einmal umgesehen wird zu Lage und Beute")
	G._uebernimm_ermittlung({"ermittlung_quelle": {"kiosk": {"look": 2, "inf": true}}})
	_check(G.offen("kiosk").is_empty(), "Zweimal umgesehen mit Informant ist alles bekannt")


func _pruefe_wand(G) -> void:
	G.reset()
	G.setze_ermittlung("kiosk", 1)
	G.team = [GameData.CREW[0].duplicate(true)]
	G.target_id = "kiosk"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.go("planner")
	await process_frame
	var p = main.current
	p._links.zeige("notiz")
	_check(p._notizwand.is_visible_in_tree() and p._links.register.karten.notiz.text.ends_with("/3"), "Die Notizwand liegt vorn und zählt die Zettel")
	_check(p._notizwand.zettel.size() == GameData.ERKENNTNISSE.size(), "Je Erkenntnis ein Zettel")
	_check(p._notizwand.zettel.informant.find_children("*", "Label", true, false)[1].text == Texte.t("notiz.frage.informant"), "Unbekanntes steht als Frage da")
	_check(not p._grid.notizen.is_empty() and p._grid.notizen.all(func(n): return G.kennt("kiosk", n.id)), "Im Grundriss stehen nur bekannte Nummern")
	for id in GameData.ERKENNTNISSE:
		_check(_zeichen(p, id) == ("✓" if G.kennt("kiosk", id) else "?"), "%s: Haken wenn geklärt, Fragezeichen wenn offen" % id)
	p._notizwand.zettel.tag.pressed.emit()
	_check(p._grid.notizen.any(func(n): return n.id == "tag" and n.gewaehlt), "Ein Klick auf den Zettel hebt die Stelle hervor")
	var marke: Dictionary = p._grid.notizen.filter(func(n): return n.id == "tag")[0]
	p._menu_entries = []
	p._on_map_click(marke.feld)
	_check(not p._menu_entries.is_empty(), "Eine Nummer fängt keinen Klick ab: das Feld bietet seine Aktionen an")
	for menue in p.find_children("*", "PopupMenu", true, false):
		menue.hide()
	p._links.zeige("vorhaben")
	_check(not p._notizwand.is_visible_in_tree() and p._grid.notizen.is_empty(), "Hinter einer anderen Karte verschwinden die Nummern")
	await _pruefe_wegschieben(p)
	p._links.zeige("notiz")
	var stunde: float = G.hour
	var zeit: String = p._zeit_lbl.text
	p._notizwand.zettel.informant.pressed.emit()
	_check(G.kennt("kiosk", "informant") and G.hour > stunde and p._zeit_lbl.text != zeit, "Ein grauer Zettel beschafft die Antwort in der Planung")
	_check(p._notizwand.meldung.text == Texte.t("notiz.neu_informant") and p._notizwand.zettel.informant.find_children("*", "Label", true, false)[1].text == Texte.t("notiz.informant"), "Der Zettel wird gelb und die Wand meldet es")
	G.money = 0
	G.wissen.erase("kiosk")
	p._ermittle("informant")
	_check(not G.kennt("kiosk", "informant") and p._notizwand.meldung.text == Texte.t("notiz.zu_wenig_geld"), "Ohne Geld kein Informant")
	load("res://scripts/ui/ui.gd").klapp_stand.clear()
	main.go("planner")
	await process_frame
	_check(main.current._notizwand.is_visible_in_tree(), "Ohne jedes Wissen beginnt die Planung mit der Notizwand")


## Das Zeichen oben rechts auf dem Zettel.
func _zeichen(p, id: String) -> String:
	return p._notizwand.zettel[id].get_children().back().text


## Weggeschoben bleibt links nur die Randleiste; ihr Knopf holt die Karte zurück, der Grundriss gewinnt Breite.
func _pruefe_wegschieben(p) -> void:
	var breit: float = p._grid.size.x
	p._links.zu_knopf.pressed.emit()
	await process_frame
	await process_frame
	_check(not p._links.visible and p._links.rand.visible and p._grid.size.x > breit + 200.0, "Weggeschoben gehört die Breite dem Grundriss")
	p._links.rand.get_child(0).pressed.emit()
	_check(p._links.visible and not p._links.rand.visible, "Der Knopf am Rand holt die Karten zurück")
