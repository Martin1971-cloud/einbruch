extends SceneTree
## Tür-Material im Editor: Holz oder Metall steht an der Tür und bestimmt im Spiel das Werkzeug.
## Holz öffnet der Schlüsselbund, Metall braucht den Tresor-Werkzeugsatz (Schneidbrenner). Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_tuer_material.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet2")
	var wand := _feld_mit(editor, "W")

	editor._palette.kachel("zeichen", "D", "stahl").button_pressed = true
	editor._klick(wand)
	editor._werkzeuge.waehle("auswahl")
	var tuer := _tuer_bei(editor, wand)
	_pruefe("Innentür aus Metall steht als Tür an der Wand", editor._zeichen_bei(wand) == "D" and not tuer.is_empty())
	_pruefe("Die Metalltür hat das Material Metall", str(tuer.get("kind", "")) == "stahl")
	_pruefe("Metalltür: der Schneidbrenner öffnet sie", GameData.TOOLS.schneidbrenner.obj == SimKarte.door_tool(tuer))
	_pruefe("Metalltür: das Brecheisen öffnet sie nicht", GameData.TOOLS.crowbar.obj != SimKarte.door_tool(tuer))

	editor._waehle(wand)
	editor._aktion_gewaehlt(_nummer(editor, "tuer_material", "holz", ""))
	tuer = _tuer_bei(editor, wand)
	_pruefe("Die Tür lässt sich zur Holztür machen", str(tuer.get("kind", "")) == "holz")
	_pruefe("Holztür: das Brecheisen öffnet sie", GameData.TOOLS.crowbar.obj == SimKarte.door_tool(tuer))

	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _feld_mit(editor: Control, zeichen: String) -> Vector2i:
	for y in range(editor._ansicht.von, editor._ansicht.bis):
		for x in range(editor._ansicht.zeilen[0].length()):
			var feld := Vector2i(x, y)
			if editor._zeichen_bei(feld) == zeichen:
				return feld
	return Vector2i(-1, -1)


## Die Nummer des Knopfs zum angeklickten Objekt, mit dieser Art, diesem Parameter und diesem Material.
func _nummer(editor: Control, art: String, param: String, material: String) -> int:
	for i in range(editor._aktion_liste.size()):
		var a: Dictionary = editor._aktion_liste[i]
		if a.kind == art and a.param == param and a.get("material", "") == material:
			return i
	return -1


func _tuer_bei(editor: Control, feld: Vector2i) -> Dictionary:
	for t in editor._daten.get("doors", []):
		if Sim._v2i(t.pos) == feld:
			return t
	return {}


func _pruefe(name: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FEHL", name])
	if not ok:
		_fails += 1
