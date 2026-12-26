extends SceneTree
## Legende im Editor: jedes Zeichen einer echten Karte hat eine Bedeutung, nie nur "Objekt X".
## Aufruf: godot --headless --path . --script res://tests/test_editor_legende.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	var unbekannt := Texte.t("editor.feld_objekt")
	for z in ["H", "K", "C", "S"]:
		var bedeutung: String = editor._feldart(z)
		_pruefe("%s hat eine Bedeutung" % z, bedeutung != unbekannt % z and bedeutung != "")
	var zeichen := {}
	for name in ["kiosk", "kuriositaet", "kuriositaet2", "testhaus"]:
		for zeile in GebaeudeDatei.lade("res://gebaeude/%s.json" % name).map:
			for c in String(zeile):
				zeichen[c] = true
	var legende: Array = editor.LEGENDE_ZEICHEN + GebaeudeMoebel.CODES
	for z in zeichen.keys():
		_pruefe("Zeichen %s aus den Karten steht in der Legende" % z, z in legende)
	_pruefe("Die Legende zeigt je Zeichen einen Eintrag, die Einträge für Punkte, Beute und Blickpfeil", editor._legende.get_child_count() == legende.size() + 3)
	var rahmen: Control = editor._legende.get_parent().get_parent()
	_pruefe("Die Legende steht unten im Fenster", rahmen.get_index() == editor._wurzel.get_child_count() - 1)
	var kopf: Button = editor._legende.get_parent().get_child(0)
	_pruefe("Beim Öffnen ist die Legende zugeklappt", not editor._legende.visible)
	kopf.button_pressed = true
	_pruefe("Aufgeklappt ist die Legende da", editor._legende.visible)
	kopf.button_pressed = false
	_pruefe("Zugeklappt ist die Legende wieder weg", not editor._legende.visible)
	var bedeutungen := []
	var eintraege: Array[Node] = editor._legende.get_children()
	eintraege.pop_back()
	eintraege.pop_back()
	eintraege.pop_back()
	for eintrag in eintraege:
		bedeutungen.append(eintrag.get_child(1).text.strip_edges())
	var sortiert := bedeutungen.duplicate()
	sortiert.sort_custom(func(a: String, b: String): return a.nocasecmp_to(b) < 0)
	_pruefe("Die Legende ist alphabetisch nach Bedeutung sortiert", bedeutungen == sortiert)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
