extends SceneTree
## Raumeditor: Einrasten, Blickrichtung, Lesen und Schreiben der Einrichtung in data.gd, Konflikte, Gruppenverschieben.
## Aufruf: godot --headless --path . --script res://tests/test_raum_daten.gd
var _fails := 0
const ZIEL := "kuriositaet"


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _index(objekte: Array, art: String, kind: String, rect: Array) -> int:
	for i in range(objekte.size()):
		var o: Dictionary = objekte[i]
		if o.art == art and o.kind == kind and o.rect == rect:
			return i
	return -1


func _zeile_mit(text: String, teil: String) -> String:
	for zeile in text.split("\n"):
		if zeile.contains(teil):
			return zeile
	return ""


func _init() -> void:
	print("== Einrasten und Schritt ==")
	_check(RaumDaten.einrasten(17.0, 16) == 16, "17 rastet auf 16 ein")
	_check(RaumDaten.einrasten(24.0, 16) == 32, "24 rastet auf 32 ein")
	_check(RaumDaten.einrasten(-9.0, 16) == -16, "negative Werte rasten symmetrisch ein")
	_check(RaumDaten.schritt_fuer("regal") == 16, "Möbel rasten auf ganze Felder ein")
	_check(RaumDaten.schritt_fuer("bild") == 4, "Wandbilder rasten fein ein")

	print("== Blickrichtung ==")
	_check(RaumDaten.blick_weiter("sued") == "west", "sued -> west")
	_check(RaumDaten.blick_weiter("ost") == "sued", "ost -> sued (Kreis schließt sich)")

	var text := FileAccess.get_file_as_string("res://scripts/data.gd")
	var objekte := RaumDaten.lies(text, ZIEL)
	var anzahl := {}
	for o in objekte:
		anzahl[o.art] = int(anzahl.get(o.art, 0)) + 1
	print("== Lesen ==")
	_check(int(anzahl.get("deko", 0)) == 6, "sechs Einrichtungsstücke aus der Dekoliste")
	_check(int(anzahl.get("moebel", 0)) == 13, "dreizehn Möbel aus dem Grundrisscode")
	_check(int(anzahl.get("beute", 0)) == 13, "dreizehn Beutestücke, ohne Türen und Fenster")
	var grid := RaumDaten.grundriss(text, ZIEL)
	_check(int(grid.w) == 320 and int(grid.h) == 336, "Grundriss hat die Größe aus den Daten")
	_check(RaumDaten.schreibe(text, ZIEL, objekte) == text, "unveränderte Objekte ergeben den gleichen Text")

	print("== Schreiben ==")
	var verschoben := objekte.duplicate(true)
	var tisch := _index(verschoben, "deko", "tisch", [240, 96, 256, 112])
	var kasse := _index(verschoben, "moebel", "kasse", [240, 96, 256, 112])
	var kassette := -1
	for i in range(verschoben.size()):
		if verschoben[i].art == "beute" and verschoben[i].id == "kassette":
			kassette = i
	_check(tisch >= 0 and kasse >= 0 and kassette >= 0, "Tisch, Kasse und Kassette sind gefunden")
	verschoben[tisch].rect = [224, 96, 240, 112]
	verschoben[kasse].rect = [224, 96, 240, 112]
	verschoben[kassette].rect = [224, 96, 240, 112]
	var neu := RaumDaten.schreibe(text, ZIEL, verschoben)
	_check(neu.split("\n").size() == text.split("\n").size() + 1, "das Möbel bekommt genau eine neue Zeile am Ende der Farbliste")
	_check(_zeile_mit(neu, "\"rect\": [224, 96, 240, 112]").contains("tisch"), "der Tisch steht an der neuen Stelle, Kommentar bleibt")
	_check(_zeile_mit(neu, "\"id\": \"kassette\"").contains("\"pos\": [14, 6]"), "die Kassette trägt die neue Feldposition")
	_check(_zeile_mit(neu, "\"kind\": \"tisch\"").contains("# Tisch für die Geldkassette"), "Kommentare bleiben erhalten")
	_check(neu.contains("[224, 96, 240, 112, \"K\"],"), "die Kasse steht als Farbfeld an der neuen Stelle, ans Ende gereiht")
	_check(neu.contains("[240, 96, 256, 112, \".\"],"), "an der alten Stelle der Kasse liegt jetzt Boden")

	var zurueck := RaumDaten.lies(neu, ZIEL)
	_check(zurueck[_index(zurueck, "moebel", "kasse", [224, 96, 240, 112])].rect == [224, 96, 240, 112], "nach dem Lesen steht die Kasse an der neuen Stelle")
	var grid_neu := RaumDaten.grundriss(neu, ZIEL)
	_check(char((grid_neu.zellen as PackedByteArray)[101 * 320 + 245]) == ".", "die alte Stelle ist danach Boden")
	_check(char((grid_neu.zellen as PackedByteArray)[101 * 320 + 225]) == "K", "die neue Stelle trägt die Kasse")

	var mit_blick := objekte.duplicate(true)
	var sessel := _index(mit_blick, "deko", "sessel", [256, 112, 272, 128])
	mit_blick[sessel].blick = "nord"
	_check(_zeile_mit(RaumDaten.schreibe(text, ZIEL, mit_blick), "\"kind\": \"sessel\"").contains("\"blick\": \"nord\""), "neuer Blick wird geschrieben")

	var mit_feld := objekte.duplicate(true)
	var pflanze := _index(mit_feld, "deko", "pflanze", [256, 144, 272, 160])
	mit_feld[pflanze].blick = "sued"
	_check(_zeile_mit(RaumDaten.schreibe(text, ZIEL, mit_feld), "[256, 144, 272, 160]").contains("\"blick\": \"sued\""), "Blick ohne vorheriges Feld wird eingefügt")

	print("== Konflikte ==")
	var kopie := objekte.duplicate(true)
	kopie[0].rect = [0, 0, 16, 16]
	_check(RaumDaten.konflikte(grid, kopie, 0).has("blockiert"), "Deko auf dem Außenbereich ist ein Konflikt")
	kopie[0].rect = [256, 144, 272, 160]
	_check(RaumDaten.konflikte(grid, kopie, 0).has("überschneidet"), "zwei Stücke auf demselben Feld überschneiden sich")
	kopie[1].rect = [9000, 0, 9016, 16]
	_check(RaumDaten.konflikte(grid, kopie, 1).has("außerhalb"), "Stück außerhalb des Grundrisses ist ein Konflikt")
	var regal := _index(objekte, "moebel", "regal", [48, 32, 80, 48])
	var wand := objekte.duplicate(true)
	wand[regal].rect = [64, 16, 96, 32]
	_check(RaumDaten.konflikte(grid, wand, regal).has("blockiert"), "Regal auf der Außenwand ist ein Konflikt")
	var beute_im_weg := objekte.duplicate(true)
	beute_im_weg[tisch].rect = [208, 272, 224, 288]
	_check(RaumDaten.konflikte(grid, beute_im_weg, tisch).has("Beute"), "Tisch auf fremder Beute ist ein Konflikt")

	print("== Gruppe ==")
	_check(RaumDaten.innen([240, 96, 256, 112], [240, 96, 256, 112]), "gleiche Rechtecke liegen ineinander")
	_check(not RaumDaten.innen([240, 96, 272, 112], [240, 96, 256, 112]), "größeres Rechteck liegt nicht im kleineren")

	print("== Editor ==")
	var editor: Control = load("res://scenes/tools/raum_editor.tscn").instantiate()
	root.add_child(editor)
	# In _init läuft der Szenenbaum noch nicht, _ready käme erst mit dem ersten Bild. Der Aufbau wird deshalb direkt gerufen.
	editor.call("_ready")
	var liste: Array = editor.get("_objekte")
	_check(liste.size() == 32, "Editor lädt alle Stücke und Beute aus der Datei")
	var leinwand: Control = editor.get("_leinwand")
	_check(leinwand.call("fw") == 320 and leinwand.call("fh") == 336, "Editor baut den Grundriss aus der Datei")
	var t := _index(liste, "deko", "tisch", [240, 96, 256, 112])
	editor.call("_lage_setzen", t, 224, 96)
	var tisch_neu: Array = editor.get("_objekte")[t].rect
	_check(tisch_neu == [224, 96, 240, 112], "Verschieben setzt die Lage des Tisches")
	var k := _index(editor.get("_objekte"), "moebel", "kasse", [224, 96, 240, 112])
	_check(k >= 0, "die Kasse auf dem Tisch wandert mit")
	editor.call("_lage_setzen", t, -50, 96)
	_check((editor.get("_objekte")[t].rect as Array)[0] == 0, "Lage außerhalb des Grundrisses wird auf den Rand begrenzt")
	editor.call("_rueckgaengig")
	editor.call("_rueckgaengig")
	_check(editor.get("_objekte")[t].rect == [240, 96, 256, 112], "Rückgängig stellt die ursprüngliche Lage wieder her")
	editor.call("_wiederherstellen")
	_check((editor.get("_objekte")[t].rect as Array)[0] == 224, "Wiederholen holt die Lage zurück")
	editor.call("_rueckgaengig")
	var regal_index := _index(editor.get("_objekte"), "moebel", "regal", [48, 32, 80, 48])
	editor.call("_waehle", regal_index)
	_check(int(editor.get("_auswahl")) == regal_index, "Auswahl wechselt auf das gewählte Regal")
	var sessel_index := _index(editor.get("_objekte"), "deko", "sessel", [256, 112, 272, 128])
	editor.call("_waehle", sessel_index)
	editor.call("_blick_gewaehlt", 2)
	_check(editor.get("_objekte")[sessel_index].get("blick") == "nord", "Blick aus dem Eigenschaftenfeld wird übernommen")
	editor.queue_free()

	print("")
	if _fails == 0:
		print("Alle Tests bestanden.")
	else:
		print("%d Test(s) fehlgeschlagen." % _fails)
	quit(_fails)
