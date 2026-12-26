extends SceneTree
## Die eine Liste der Leiste (daten/katalog.json): Jedes Möbel und jede Beute steht genau einmal darin, unter einer
## Gruppe mit Namen. Dazu die Bedienstellen (Vitrine, Theke, Kasse, Tresor) und leere Behälter.
## Aufruf: godot --headless --path . --script res://tests/test_editor_katalog.gd
var _fails := 0


func _init() -> void:
	_pruefe_vollstaendig()
	_pruefe_bilder()
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet")
	_pruefe_bedienstellen(editor)
	_pruefe_kasse_und_theke(editor)
	_pruefe_leer(editor)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_vollstaendig() -> void:
	var moebel := []
	var beute := []
	var ohne_namen := []
	for kategorie in GameData.KATALOG:
		for gruppe in GameData.KATALOG[kategorie]:
			(beute if kategorie == "beute" else moebel).append_array(gruppe.eintraege)
			for sprache in ["de", "en"]:
				Texte.sprache = sprache
				if Texte.t("editor.kat_%s" % gruppe.gruppe) == "editor.kat_%s" % gruppe.gruppe:
					ohne_namen.append(gruppe.gruppe)
	Texte.sprache = "de"
	var alle_moebel: Array = GebaeudeMoebel.CODES + GebaeudeMoebel.BEDIENSTELLEN
	var alle_beute: Array = GameData.ITEMS.keys().filter(func(id): return GameData.ITEMS[id].kat != "deko")
	moebel.sort()
	alle_moebel.sort()
	beute.sort()
	alle_beute.sort()
	_pruefe("Jedes Möbel steht genau einmal im Katalog", moebel == alle_moebel)
	_pruefe("Jede Beute steht genau einmal im Katalog, leere Behälter nicht", beute == alle_beute)
	_pruefe("Jede Gruppe hat einen Namen: %s" % [ohne_namen], ohne_namen.is_empty())


## Die Kasse darf auf die Theke, und gespeichert bleibt die Theke ein Stück, auch senkrecht und unter der Kasse.
func _pruefe_kasse_und_theke(editor: Control) -> void:
	var d: Dictionary = {"map": ["....", ".H..", ".H..", "...."], "fine": {}}
	_pruefe("Kasse lässt sich auf die Theke setzen", GebaeudeMoebel.setze(d, Vector2i(1, 2), "K") == "" and d.map[2] == ".K..")
	GebaeudeDatei.aktualisiere_zeichnung(d)
	_pruefe("Senkrechte Theke bleibt ein Stück unter der Kasse", d.fine.paint.has([16, 16, 32, 48, "H"]) and d.fine.paint.has([16, 32, 32, 48, "K"]))
	_pruefe("Ohne Kasse ist wieder Theke da", GebaeudeMoebel.entferne(d, Vector2i(1, 2)) == "" and d.map[2] == ".H..")
	var allein := GebaeudeDatei.paint_aus_karte(["K."])
	_pruefe("Eine einzelne Kasse bekommt eine Theke darunter", allein[0] == [0, 0, 16, 16, "H"] and allein[1] == [0, 0, 16, 16, "K"])
	var tisch := GebaeudeDatei.paint_aus_karte(["K."], [{"kind": "tisch", "rect": [0, 0, 16, 16]}])
	_pruefe("Auf einem Tisch braucht sie keine", tisch.filter(func(r): return r[4] == "H").is_empty())


## Die Leiste zeigt, was das Spiel baut: die Vitrine aus dem 3D-Modell, den Tresor wie in der 3D-Ansicht.
func _pruefe_bilder() -> void:
	_pruefe("Vitrine zeigt das neue Modell", EditorBilder.pfad("C") == EditorBilder.VITRINE and ResourceLoader.exists(EditorBilder.VITRINE))
	_pruefe("Tresor zeigt das Bild aus dem Spiel", EditorBilder.pfad("S") == GameData.SAFE_KORPUS_BILD)
	EditorBilder.eigene_typen = {"R": "regal_glb", "H": "theke_echt"}
	_pruefe("Eigene Möbeltypen des Gebäudes gehen vor", EditorBilder.pfad("R") == GameData.MOEBEL_BILD.regal_glb.sued and EditorBilder.pfad("H") == GameData.MOEBEL_BILD.theke_echt.sued)
	EditorBilder.eigene_typen = {}
	var reihen := GebaeudeDatei.reihen(["HH.H", "...H", "H..."], "H")
	_pruefe("Thekenfelder werden zu Reihen", Array(reihen) == [Rect2i(0, 0, 2, 1), Rect2i(3, 0, 1, 2), Rect2i(0, 2, 1, 1)])
	_pruefe("Ohne eigene Typen gilt der Standard", EditorBilder.pfad("R") == GameData.MOEBEL_BILD.regal.sued)


func _pruefe_bedienstellen(editor: Control) -> void:
	for code in GebaeudeMoebel.BEDIENSTELLEN:
		var feld := _freies_feld(editor)
		editor._palette.kachel("moebel", code).button_pressed = true
		editor._klick(feld)
		editor._werkzeuge.waehle("auswahl")
		_pruefe("%s lässt sich setzen" % code, editor._zeichen_bei(feld) == code)
		editor._waehle(feld)
		var arten: Array = editor._aktion_liste.map(func(a): return a.kind)
		_pruefe("%s lässt sich entfernen, aber nicht drehen" % code, "moebel_entfernen" in arten and not "moebel_drehen" in arten)
		editor._aktion_gewaehlt(arten.find("moebel_entfernen"))
		_pruefe("%s ist wieder weg" % code, editor._zeichen_bei(feld) == ".")
	var lang: Array = editor._daten.vitrinen_lang
	var anfang := Vector2i(Vector2(lang[0][0], lang[0][1]) / Sim.SUB)
	editor._daten.loot = []
	_pruefe("Ein Stück der langen Vitrine entfernen", GebaeudeMoebel.entferne(editor._daten, anfang) == "" and editor._daten.vitrinen_lang.is_empty())


func _pruefe_leer(editor: Control) -> void:
	var feld := _freies_feld(editor)
	GebaeudeMoebel.setze(editor._daten, feld, "C")
	editor._waehle(feld)
	editor._aktion_gewaehlt(_nummer(editor, "beute_setzen"))
	var eintrag := GebaeudeBeute.eintrag_bei(editor._daten, feld)
	_pruefe("Die Vitrine ist als leer markiert", eintrag.get("leer", false) and int(eintrag.value) == 0)
	_pruefe("Rechts steht „leer“ statt der Kennung", editor._eigenschaften.titel.text == Texte.t("editor.name_leer") % Texte.t("code.c"))
	editor._aktion_gewaehlt(_nummer(editor, "beute_entfernen"))
	_pruefe("Die Markierung lässt sich entfernen", GebaeudeBeute.eintrag_bei(editor._daten, feld).is_empty())
	for id in GameData.ITEMS:
		if GameData.ITEMS[id].kat == "deko" and GameData.ITEMS[id].unter == "vitrine":
			editor._daten.loot.append({"id": id, "pos": [0, 0], "leer": true, "value": 0})
	editor._waehle(feld)
	_pruefe("Sind alle vergeben, ist der Knopf gesperrt und nennt den Grund", editor._aktion_liste.any(func(a): return a.kind == "beute_setzen" and a.sperre and a.grund != ""))


func _nummer(editor: Control, art: String) -> int:
	return editor._aktion_liste.map(func(a): return a.kind).find(art)


func _freies_feld(editor: Control) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		for x in String(editor._daten.map[y]).length():
			var f := Vector2i(x, y)
			if editor._zeichen_bei(f) == "." and GebaeudeBeute.eintrag_bei(editor._daten, f).is_empty():
				return f
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
