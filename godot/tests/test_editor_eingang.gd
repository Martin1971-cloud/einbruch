extends SceneTree
## Haupteingang im Editor: eine Wand oder Tür wird Eingangstür, dafür braucht sie ein Außenfeld davor.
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
	await process_frame
	editor._daten = d
	editor._waehle(Vector2i(7, 1))
	var kinds: Array = editor._aktion_liste.map(func(a): return a.kind)
	_pruefe("Das Menü der Eingangstür bietet Aufheben an", "eingang_aufheben" in kinds)
	GebaeudeEingang.aufheben(d)
	_pruefe("Aufheben nimmt den Haupteingang zurück", not GebaeudeEingang.ist_eingang(d, Vector2i(7, 1)))

	var frisch := GebaeudeDatei.leer(12, 10, 1)
	editor._daten = frisch
	var setzen := {"kind": "eingang_setzen", "param": "", "name": "Eingang"}
	_pruefe("Eine Wand am Außenfeld wird direkt Eingangstür", not editor._pruefe_aktion(Vector2i(7, 1), setzen).sperre)
	editor._wende_an(frisch, Vector2i(7, 1), setzen)
	_pruefe("Eingangstür auf der Wand: Feld ist Tür und Tür steht in der Liste", frisch.map[1][7] == "D" and frisch.doors.size() == 1 and GebaeudeEingang.ist_eingang(frisch, Vector2i(7, 1)))
	var entfernen := {"kind": "zeichen", "param": ".", "name": "Tür entfernen"}
	_pruefe("Eine Tür lässt sich entfernen, auch wenn sie Eingang ist", not editor._pruefe_aktion(Vector2i(7, 1), entfernen).sperre)
	editor._wende_an(frisch, Vector2i(7, 1), entfernen)
	_pruefe("Nach dem Entfernen ist die Tür aus Grundriss und Liste verschwunden", frisch.map[1][7] == "." and frisch.doors.is_empty() and frisch.points.is_empty())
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
