extends SceneTree
## Haupteingang im Editor: eine Tür wird per Rechtsklick Eingangstür, dafür braucht sie ein Außenfeld davor.
## Ohne Haupteingang sagt die Regel A03 das ausdrücklich. Es wird nichts gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_eingang.gd
var _fails := 0


func _init() -> void:
	var d := GebaeudeDatei.leer(12, 10, 1)
	_setze_zeichen(d, Vector2i(7, 1), "D")
	_setze_zeichen(d, Vector2i(9, 1), "F")
	var befunde := Regeln.aussenzugang(d.map, d)
	_pruefe("Ohne Haupteingang nennt der Hinweis den fehlenden Eingang", befunde.size() == 1 and befunde[0].text == "regel.a03_kein_eingang")
	_pruefe("Ohne Haupteingang fehlt ein Außenfeld", not GebaeudeEingang.ist_eingang(d, Vector2i(7, 1)))
	_pruefe("Eine Tür an der Wand wird Eingangstür", GebaeudeEingang.setze(d, Vector2i(7, 1)) == "")
	_pruefe("Die Eingangstür steht in den Punkten", d.points.eingangstuer == [7, 1] and d.points.aussen_eingang == [7, 0])
	_pruefe("Mit Eingangstür ist das Fenster erreichbar", Regeln.aussenzugang(d.map, d).is_empty())
	_pruefe("Ohne Außenfeld davor gelingt es nicht", GebaeudeEingang.setze(d, Vector2i(7, 3)) == "editor.eingang_kein_aussen")

	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	editor._daten = d
	var kinds: Array = editor._aktionen(Vector2i(7, 1)).map(func(a): return a.kind)
	_pruefe("Das Menü der Eingangstür bietet Aufheben an", "eingang_aufheben" in kinds)
	GebaeudeEingang.aufheben(d)
	_pruefe("Aufheben nimmt den Haupteingang zurück", not GebaeudeEingang.ist_eingang(d, Vector2i(7, 1)))
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _setze_zeichen(d: Dictionary, feld: Vector2i, zeichen: String) -> void:
	var zeile := String(d.map[feld.y])
	d.map[feld.y] = zeile.substr(0, feld.x) + zeichen + zeile.substr(feld.x + 1)


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
