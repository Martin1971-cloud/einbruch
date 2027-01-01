extends SceneTree
## Blickpfeil im Grundriss: ein gedrehtes Möbel zeigt seine Blickrichtung als Pfeil und in der Infozeile.
## Geprüft wird im Editor an einer Kopie von kuriositaet, nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_blick_pfeil.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	var daten: Dictionary = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")))
	daten.erase("moebel")
	daten.loot = []
	var feld := _freies_feld(daten)
	_pruefe("Es gibt ein freies Feld", feld.x >= 0)
	_pruefe("Eine Pflanze steht auf dem Feld", GebaeudeMoebel.setze(daten, feld, "N") == "")

	editor._daten = daten
	editor._zeige_etage(editor._etage)
	_pruefe("Ohne Drehung zeigt der Pfeil die Richtung nach den Wänden", editor._ansicht.blick_objekte.size() == 1 and editor._ansicht.blick_objekte[0].blick in GebaeudeMoebel.BLICKE)
	_pruefe("Ohne Drehung steht keine Richtung im Möbel", not daten.moebel[0].has("blick"))

	var angezeigt: String = editor._blick_von(daten.moebel[0])
	editor._wende_an(daten, feld, {"kind": "moebel_drehen"})
	var weiter: String = GebaeudeMoebel.BLICKE[(GebaeudeMoebel.BLICKE.find(angezeigt) + 1) % GebaeudeMoebel.BLICKE.size()]
	_pruefe("Die erste Drehung startet bei der angezeigten Richtung", daten.moebel[0].get("blick", "") == weiter)
	daten.moebel[0]["blick"] = "sued"
	editor._zeige_etage(editor._etage)
	_pruefe("Das gedrehte Möbel steht im Grundriss mit Pfeil", editor._ansicht.blick_objekte.size() == 1)
	var pfeil := GrundrissAnsicht.pfeil_punkte(editor._ansicht.blick_objekte[0])
	_pruefe("Süd zeigt nach unten", pfeil[1].y > pfeil[0].y and is_equal_approx(pfeil[1].x, pfeil[0].x))
	_pruefe("Die Infozeile nennt Süd", editor._beschreibe_feld(feld).contains(Texte.t("editor.blick_sued")))

	GebaeudeMoebel.drehe(daten, feld)
	editor._zeige_etage(editor._etage)
	pfeil = GrundrissAnsicht.pfeil_punkte(editor._ansicht.blick_objekte[0])
	_pruefe("Ost zeigt nach rechts", pfeil[1].x > pfeil[0].x and is_equal_approx(pfeil[1].y, pfeil[0].y))
	_pruefe("Die Infozeile nennt Ost", editor._beschreibe_feld(feld).contains(Texte.t("editor.blick_ost")))
	_pruefe("Die Spitze bleibt innerhalb des Möbels", pfeil[1].x <= feld.x + 1.0 and pfeil[1].x >= feld.x)

	print("Ergebnis: %d Fehler" % _fails)
	editor.queue_free()
	quit(_fails)


func _freies_feld(daten: Dictionary) -> Vector2i:
	for y in range(daten.map.size()):
		for x in range(daten.map[y].length()):
			if daten.map[y][x] == "." and not _beute_dort(daten, Vector2i(x, y)) and not GebaeudeDeko.steht_dort(daten, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _beute_dort(daten: Dictionary, feld: Vector2i) -> bool:
	for l in daten.loot:
		if Vector2i(int(l.pos[0]), int(l.pos[1])) == feld:
			return true
	return false


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
