extends SceneTree
## Zierstücke im Gebäude-Editor: setzen über die Leiste, ziehen, drehen, löschen, rückgängig. Auf Teppichen darf
## etwas stehen, auf Wänden liegt nichts.
## Aufruf: godot --headless --path . --script res://tests/test_editor_deko.gd

var _fails := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	root.add_child(editor)
	await process_frame
	editor._lade("kuriositaet")
	for gruppe in GameData.KATALOG.stuecke:
		for e in gruppe.eintraege:
			_check(editor._palette.kachel("deko", e.art) != null, "%s hat eine Kachel" % e.art)
	var d: Dictionary = editor._daten
	var vorher: int = d.deko.size()
	d.map = d.map.duplicate()
	var feld := _freier_platz(editor, Vector2i(3, 2))
	editor._palette.kachel("deko", "teppich").button_pressed = true
	editor._zeige_vorschau(feld)
	_check(editor._ansicht.vorschau.groesse == Vector2i(3, 2), "Die Vorschau zeigt die Grundfläche")
	_setze(editor, "teppich", feld)
	_check(editor._daten.deko.size() == vorher + 1, "Teppich ist gesetzt")
	_setze(editor, "fass", feld)
	_check(editor._daten.deko.size() == vorher + 2, "Auf dem Teppich steht ein Fass")
	_setze(editor, "fass", feld)
	_check(editor._daten.deko.size() == vorher + 2, "Kein zweites Fass an derselben Stelle")
	editor._waehle(feld)
	_check(editor._objekt_name(feld) == Texte.t("deko.fass"), "Ausgewählt ist das Fass, nicht der Teppich darunter")
	var ziel := feld + Vector2i(1, 0)
	editor._verschieben_gewaehlt(feld, ziel)
	_check(GebaeudeDeko.steht_dort(editor._daten, ziel) and not GebaeudeDeko.steht_dort(editor._daten, feld), "Ziehen verschiebt nur das Fass")
	editor._wirke("loeschen", ziel)
	editor._wirke("loeschen", feld)
	_check(editor._daten.deko.size() == vorher, "Löschen nimmt Fass und Teppich weg")
	editor._rueckgaengig()
	_check(editor._daten.deko.size() == vorher + 1, "Rückgängig bringt den Teppich zurück")
	var teppich := GebaeudeDeko.eintrag_bei(editor._daten, feld)
	var breite: float = teppich.rect[2] - teppich.rect[0]
	var gedreht := GebaeudeDeko.drehe(editor._daten, feld) == ""
	var neu := GebaeudeDeko.eintrag_bei(editor._daten, feld)
	_check(gedreht and neu.blick == "ost" and neu.rect[3] - neu.rect[1] == breite, "Drehen tauscht Breite und Tiefe")
	editor._waehle(feld)
	editor._rueckgaengig()
	editor._wiederholen()
	editor._fuehre_aus(feld, {"kind": "deko_entfernen", "param": "", "name": ""})
	editor._rueckgaengig()
	_check(editor._aktion_liste.any(func(a): return a.kind == "deko_entfernen"), "Nach Rückgängig zeigen die Eigenschaften wieder das Stück")
	var wand := _feld_mit(editor, "W")
	var anzahl: int = editor._daten.deko.size()
	_setze(editor, "standuhr", wand)
	_check(editor._daten.deko.size() == anzahl, "Auf der Wand steht nichts")
	_pruefe_teppich(editor)
	_pruefe_wand(editor)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)


## Stuhl, Schrank, Vitrine und Tisch stehen auf dem Teppich.
func _pruefe_teppich(editor: Control) -> void:
	editor._lade("kuriositaet")
	var d: Dictionary = editor._daten
	var feld := _freier_platz(editor, Vector2i(3, 2))
	_check(GebaeudeDeko.setze(d, feld, "teppich") == "", "Teppich für die Möbelprobe")
	for code in ["E", "R", "C", "L"]:
		var gesetzt := GebaeudeMoebel.setze(d, feld, code) == ""
		_check(gesetzt and GebaeudeMoebel.entferne(d, feld) == "", "%s steht auf dem Teppich" % code)


## Wandstücke brauchen eine Wand im Rücken, zeigen in den Raum und werden sonst gemeldet.
func _pruefe_wand(editor: Control) -> void:
	editor._lade("kuriositaet")
	var d: Dictionary = editor._daten
	_check(Regeln.wandstuecke(d.map, d).is_empty(), "Im Laden steht jedes Wandstück richtig")
	var mitte := _freier_platz(editor, Vector2i(3, 3)) + Vector2i.ONE
	_check(GebaeudeDeko.setze(d, mitte, "standuhr") == "editor.braucht_wand", "Mitten im Raum steht keine Standuhr")
	var seite := Vector2i(-1, -1)
	for y in range(1, d.map.size() - 1):
		for x in range(1, String(d.map[y]).length()):
			var f := Vector2i(x, y)
			if seite.x < 0 and editor._zeichen_bei(f + Vector2i.LEFT) == "W" and editor._zeichen_bei(f + Vector2i.UP) == "." \
					and GebaeudeDeko.setze(d.duplicate(true), f, "spiegel") == "" and editor._zeichen_bei(f + Vector2i.DOWN + Vector2i.LEFT) == "W" \
					and GebaeudeDeko.setze(d.duplicate(true), f, "regal_messing") == "" and editor._zeichen_bei(f + Vector2i.DOWN) == ".":
				seite = f
	_check(GebaeudeDeko.setze(d, seite, "spiegel") == "" and d.deko.back().blick == "ost", "Der Spiegel zeigt von der Wand in den Raum")
	var regal := d.duplicate(true)
	regal.deko.pop_back()
	var gesetzt := GebaeudeDeko.setze(regal, seite, "regal_messing") == ""
	var r: Array = regal.deko.back().rect
	_check(gesetzt and r[3] - r[1] > r[2] - r[0], "An der Seitenwand steht das Regal quer")
	d.deko.back().blick = "west"
	_check(Regeln.wandstuecke(d.map, d).size() == 1, "Ein Stück, das zur Wand zeigt, wird gemeldet")


func _setze(editor: Control, art: String, feld: Vector2i) -> void:
	editor._palette.kachel("deko", art).button_pressed = true
	editor._klick(feld)


func _feld_mit(editor: Control, zeichen: String) -> Vector2i:
	for y in editor._daten.map.size():
		var x := String(editor._daten.map[y]).find(zeichen)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


## Erstes Rechteck aus freiem Boden ohne Beute, Punkt und Zierstück.
func _freier_platz(editor: Control, groesse: Vector2i) -> Vector2i:
	var d: Dictionary = editor._daten
	for y in range(1, d.map.size()):
		for x in String(d.map[y]).length():
			var frei := true
			for dy in groesse.y:
				for dx in groesse.x:
					var f := Vector2i(x + dx, y + dy)
					frei = frei and editor._zeichen_bei(f) == "." and GebaeudeDeko.eintrag_bei(d, f).is_empty() \
						and GebaeudeBeute.eintrag_bei(d, f).is_empty() and not d.points.values().any(func(p): return Sim._v2i(p) == f)
			if frei and editor._zeichen_bei(Vector2i(x, y - 1)) == ".":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _check(ok: bool, text: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + text)
	if not ok:
		_fails += 1
