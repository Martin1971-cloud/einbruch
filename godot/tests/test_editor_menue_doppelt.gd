extends SceneTree
## In den Menüs des Editors steht jeder Eintrag je Gruppe einmal, Untergruppen heißen nicht wie ihre Gruppe,
## und Doppelstücke fürs Prüfgebäude stehen in einer eigenen Gruppe.
## Aufruf: godot --headless --path . --script res://tests/test_editor_menue_doppelt.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	for sprache in ["de", "en"]:
		Texte.sprache = sprache
		editor._lade("kiosk")
		var doppelt := {}
		var karte: Array = editor._daten.map
		for y in karte.size():
			for x in String(karte[0]).length():
				_suche(editor._aktionen(Vector2i(x, y)), "", doppelt)
		_pruefe("Keine doppelten Einträge (%s): %s" % [sprache, doppelt.keys()], doppelt.is_empty())
	Texte.sprache = "de"
	var weg := {}
	for gruppe in editor._beute_gruppen(Vector2i.ZERO, false):
		for kind in gruppe.kinder:
			for blatt in kind.get("kinder", [kind]):
				weg[blatt.param] = gruppe.name
	_pruefe("Das zweite Münzstück steht nur beim Prüfgebäude", weg.muenzen_og == Texte.t("editor.kat_pruefung"))
	_pruefe("Die Münzsammlung bleibt bei Metall", weg.muenzen == Texte.t("editor.kat_metall"))
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Gleiche Namen nebeneinander und Untergruppen, die wie ihre Gruppe heißen.
func _suche(knoten: Array, ueber: String, doppelt: Dictionary) -> void:
	var namen := {}
	for k in knoten:
		if namen.has(k.name) or k.name == ueber:
			doppelt["%s > %s" % [ueber, k.name]] = true
		namen[k.name] = true
		if k.has("kinder"):
			_suche(k.kinder, k.name, doppelt)


func _pruefe(name: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", name])
	if not ok:
		_fails += 1
