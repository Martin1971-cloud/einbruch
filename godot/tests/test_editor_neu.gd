extends SceneTree
## Neues Gebäude im Editor: Namensregel, leere Karte und die Abweisungen im Dialog.
## Es wird nichts im Gebäudeordner angelegt, nur bei gültigen Namen würde es das tun.
## Aufruf: godot --headless --path . --script res://tests/test_editor_neu.gd
var _fails := 0


func _init() -> void:
	_pruefe_namen()
	_pruefe_leer()
	await _pruefe_dialog()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_namen() -> void:
	_pruefe("Kleinbuchstaben mit Unterstrich sind gültig", GebaeudeDatei.id_gueltig("mein_laden"))
	_pruefe("Ziffern nach dem Anfang sind gültig", GebaeudeDatei.id_gueltig("laden2"))
	_pruefe("Großbuchstaben sind ungültig", not GebaeudeDatei.id_gueltig("Laden"))
	_pruefe("Ein Bindestrich ist ungültig", not GebaeudeDatei.id_gueltig("laden-2"))
	_pruefe("Eine Ziffer am Anfang ist ungültig", not GebaeudeDatei.id_gueltig("2laden"))
	_pruefe("Umlaute sind ungültig", not GebaeudeDatei.id_gueltig("bäcker"))
	_pruefe("Ein leerer Name ist ungültig", not GebaeudeDatei.id_gueltig(""))


func _pruefe_leer() -> void:
	var d := GebaeudeDatei.leer(12, 10, 1)
	var karte: Array = d.map
	_pruefe("Karte hat Innenhöhe plus Rand", karte.size() == 14)
	_pruefe("Jede Zeile hat Innenbreite plus Rand", karte.all(func(z): return String(z).length() == 16))
	_pruefe("Außen ist o", karte[0][0] == "o")
	_pruefe("Die Außenwand ist W", karte[1][1] == "W")
	_pruefe("Innen ist Boden", karte[2][2] == ".")
	_pruefe("Keine Tür, keine Beute, keine Punkte", d.doors.is_empty() and d.loot.is_empty() and d.points.is_empty())
	_pruefe("Zeichnung passt zur Karte", d.fine.paint == GebaeudeDatei.paint_aus_karte(karte))
	_pruefe("Ohne Außeneingang gibt es keine Laufwegbefunde", Regeln.laufwege("leer", d).is_empty())
	var zwei := GebaeudeDatei.leer(12, 10, 2)
	_pruefe("Zwei Etagen ergeben zwei Blöcke untereinander", zwei.map.size() == 28 and zwei.map[14][1] == "o" and zwei.map[15][1] == "W")
	_pruefe("Die Etagen liegen in den Zeilen 0–14 und 14–28", zwei.floors.size() == 2 and zwei.floors[1].rows == [14, 28])
	_pruefe("Die zweite Etage heißt OG", zwei.floors[1].name == "OG")
	_pruefe("Eine Etage ist mehr als vier nicht", GebaeudeDatei.leer(12, 10, 9).floors.size() == 4)


func _pruefe_dialog() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._neu_id.text = "kiosk"
	editor._neu_bestaetigt()
	_pruefe("Ein vorhandener Name wird abgewiesen", editor._neu_fehler.text == Texte.t("editor.neu_vorhanden") % "kiosk")
	editor._neu_id.text = "Kiosk"
	editor._neu_bestaetigt()
	_pruefe("Ein ungültiger Name wird abgewiesen", editor._neu_fehler.text == Texte.t("editor.neu_id_ungueltig"))
	_pruefe("Der Dialog hat Name, Breite und Höhe", editor._neu_dialog.get_child_count() > 0 and editor._neu_breite.value == 12)
	editor._neu_id.text = "kiosk"
	editor._neu_id.text_submitted.emit("kiosk")
	_pruefe("Enter im Namensfeld meldet denselben Fehler", editor._neu_fehler.text == Texte.t("editor.neu_vorhanden") % "kiosk")
	editor._daten = GebaeudeDatei.leer(12, 10, 2)
	editor._baue_etagen_knoepfe()
	_pruefe("Zwei Etagen bekommen zwei Knöpfe mit EG und OG", editor._etagen_knoepfe.get_child_count() == 2 and editor._etagen_knoepfe.get_child(1).text == "OG")
	editor.queue_free()


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
