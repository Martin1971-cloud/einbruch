extends SceneTree
## Rechenlogik des Raumeditors: Einrasten, Blickrichtung, Schreiben in data.gd, Konflikte.
## Aufruf: godot --headless --path . --script res://tests/test_raum_daten.gd
var _fails := 0
const ZIEL := "kuriositaet"


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _kopie() -> Array:
	return (GameData.DEKO[ZIEL] as Array).duplicate(true)


func _init() -> void:
	print("== Einrasten und Schritt ==")
	_check(RaumDaten.einrasten(17.0, 16) == 16, "17 rastet auf 16 ein")
	_check(RaumDaten.einrasten(24.0, 16) == 32, "24 rastet auf 32 ein")
	_check(RaumDaten.einrasten(-9.0, 16) == -16, "negative Werte rasten symmetrisch ein")
	_check(RaumDaten.schritt_fuer([0, 0, 16, 16]) == 16, "Möbel rasten auf ganze Felder ein")
	_check(RaumDaten.schritt_fuer([0, 0, 4, 16]) == 4, "Wandbilder rasten fein ein")

	print("== Blickrichtung ==")
	_check(RaumDaten.blick_weiter("sued") == "west", "sued -> west")
	_check(RaumDaten.blick_weiter("ost") == "sued", "ost -> sued (Kreis schließt sich)")

	print("== Schreiben in data.gd ==")
	var text := FileAccess.get_file_as_string("res://scripts/data.gd")
	var eintraege := _kopie()
	_check(RaumDaten.eintrags_anzahl(text, ZIEL) == eintraege.size(), "Anzahl der Einträge im Block stimmt mit den Daten überein")
	_check(RaumDaten.schreibe_deko(text, ZIEL, eintraege) == text, "unveränderte Daten ergeben den gleichen Text (Rücksprung ohne Änderung)")

	var verschoben := _kopie()
	verschoben[0].rect = [224, 80, 240, 96]
	var neu := RaumDaten.schreibe_deko(text, ZIEL, verschoben)
	var alt_zeilen := text.split("\n")
	var neu_zeilen := neu.split("\n")
	_check(alt_zeilen.size() == neu_zeilen.size(), "Zeilenzahl bleibt gleich")
	var geaendert := []
	for k in range(alt_zeilen.size()):
		if alt_zeilen[k] != neu_zeilen[k]:
			geaendert.append(k)
	_check(geaendert.size() == 1, "genau eine Zeile ändert sich")
	if geaendert.size() == 1:
		_check(neu_zeilen[geaendert[0]].contains("\"rect\": [224, 80, 240, 96]"), "die neue Lage steht in der Zeile")
		_check(neu_zeilen[geaendert[0]].contains("# Tisch für die Geldkassette"), "der Kommentar der Zeile bleibt erhalten")

	var mit_blick := _kopie()
	for e in mit_blick:
		if e.kind == "sessel":
			e.blick = "nord"
	var blick_text := RaumDaten.schreibe_deko(text, ZIEL, mit_blick)
	var sessel_zeile := blick_text.split("\n")[_zeile_von(text, 4)]
	_check(sessel_zeile.contains("\"blick\": \"nord\""), "neuer Blick wird geschrieben")
	_check(not sessel_zeile.contains("\"blick\": \"ost\""), "alter Blick wird ersetzt")

	var mit_neuem_feld := _kopie()
	mit_neuem_feld[1].blick = "sued"
	var feld_text := RaumDaten.schreibe_deko(text, ZIEL, mit_neuem_feld)
	var feld_zeile := feld_text.split("\n")[_zeile_von(text, 1)]
	_check(feld_zeile.contains("\"blick\": \"sued\"") and feld_zeile.contains("}"), "Blick ohne vorheriges Feld wird in den Eintrag eingefügt")

	_check(RaumDaten.schreibe_deko(text, ZIEL, _kopie().slice(1)) == text, "falsche Anzahl ändert den Text nicht")

	print("== Konflikte ==")
	var grenze := _kopie()
	grenze[0].rect = [0, 0, 16, 16]
	_check(RaumDaten.konflikte(GameData.TARGETS[ZIEL], grenze, 0).has("blockiert"), "Möbel auf dem Außenbereich ist ein Konflikt")
	var doppelt := _kopie()
	doppelt[1].rect = doppelt[2].rect.duplicate()
	_check(RaumDaten.konflikte(GameData.TARGETS[ZIEL], doppelt, 1).has("überschneidet"), "zwei Möbel auf demselben Feld überschneiden sich")
	var aus := _kopie()
	aus[1].rect = [9000, 0, 9016, 16]
	_check(RaumDaten.konflikte(GameData.TARGETS[ZIEL], aus, 1).has("außerhalb"), "Möbel außerhalb des Grundrisses ist ein Konflikt")

	print("== Editor ==")
	var editor: Control = load("res://scenes/tools/raum_editor.tscn").instantiate()
	root.add_child(editor)
	# In _init läuft der Szenenbaum noch nicht, _ready käme erst mit dem ersten Bild. Der Aufbau wird deshalb direkt gerufen.
	editor.call("_ready")
	print("  info Einträge im Editor: %d, erwartet: %d" % [(editor.get("_eintraege") as Array).size(), eintraege.size()])
	_check((editor.get("_eintraege") as Array).size() == eintraege.size(), "Editor lädt alle Einträge der DEKO-Liste")
	var leinwand: Control = editor.get("_leinwand")
	_check(leinwand.call("fw") > 0 and leinwand.call("fh") > 0, "Editor baut den Grundriss")
	var lage_vorher: Array = (editor.get("_eintraege")[0].rect as Array).duplicate()
	editor.call("_lage_setzen", 0, 224, 80)
	_check(editor.get("_eintraege")[0].rect == [224, 80, 240, 96], "Verschieben setzt die Lage")
	editor.call("_lage_setzen", 0, -50, 80)
	_check(editor.get("_eintraege")[0].rect[0] == 0, "Lage außerhalb des Grundrisses wird auf den Rand begrenzt")
	editor.call("_rueckgaengig")
	editor.call("_rueckgaengig")
	_check(editor.get("_eintraege")[0].rect == lage_vorher, "Rückgängig stellt die ursprüngliche Lage wieder her")
	editor.call("_wiederherstellen")
	_check(editor.get("_eintraege")[0].rect[0] == 224, "Wiederholen holt die Lage zurück")
	editor.call("_lage_setzen_zug", 0, 240, 80)
	editor.call("_lage_setzen_zug", 0, 256, 80)
	editor.call("_rueckgaengig")
	_check(editor.get("_eintraege")[0].rect[0] == 224, "ein Zug mit der Maus ist ein einziger Rückgängig-Schritt")
	editor.call("_waehle", 4)
	_check(int(editor.get("_auswahl")) == 4, "Auswahl wechselt auf den gewählten Eintrag")
	editor.call("_blick_gewaehlt", 2)
	_check(editor.get("_eintraege")[4].get("blick") == "nord", "Blick aus dem Eigenschaftenfeld wird übernommen")
	editor.queue_free()

	print("")
	if _fails == 0:
		print("Alle Tests bestanden.")
	else:
		print("%d Test(s) fehlgeschlagen." % _fails)
	quit(_fails)


## Zeilennummer des n-ten Eintrags im DEKO-Block (zählt nur Zeilen mit {"kind").
func _zeile_von(text: String, n: int) -> int:
	var zeilen := text.split("\n")
	var start := -1
	for i in range(zeilen.size()):
		if zeilen[i].begins_with("const DEKO"):
			start = i
		elif start >= 0 and zeilen[i].strip_edges().begins_with("\"%s\": [" % ZIEL):
			var zaehler := 0
			for j in range(i + 1, zeilen.size()):
				if zeilen[j].contains("{\"kind\""):
					if zaehler == n:
						return j
					zaehler += 1
			break
	return -1
