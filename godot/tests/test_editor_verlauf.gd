extends SceneTree
## Rückgängig und Wiederholen: der Verlauf selbst und sein Einsatz im Editor (Klick, Grundfläche, Tastenkürzel).
## Es wird nichts gespeichert. Aufruf: godot --headless --path . --script res://tests/test_editor_verlauf.gd
var _fails := 0


func _init() -> void:
	_pruefe_verlauf_alleine()
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._daten = GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	editor._verlauf.leeren()
	var karten := _pruefe_klick(editor)
	_pruefe_grundflaeche(editor)
	_pruefe_tasten(editor, karten[0], karten[1])
	_pruefe_ohne_verlauf(editor, karten[1])
	print("Ergebnis: %d Fehler" % _fails)
	editor.queue_free()
	quit(_fails)


## Der Verlauf selbst: Merken, Rückgängig, Wiederholen, Begrenzung und Kopie.
func _pruefe_verlauf_alleine() -> void:
	var verlauf := EditorVerlauf.new()
	var a := {"map": ["a"]}
	var b := {"map": ["b"]}
	verlauf.merken(a)
	_pruefe("Nach dem Merken gibt es etwas zurückzunehmen", verlauf.kann_zurueck())
	_pruefe("Ohne Verlauf nichts zu wiederholen", not verlauf.kann_wiederholen())
	var zurueck := verlauf.rueckgaengig(b)
	_pruefe("Rückgängig liefert den gemerkten Zustand", zurueck == a)
	_pruefe("Rückgängig macht den Wiederholen-Verlauf verfügbar", verlauf.kann_wiederholen())
	_pruefe("Wiederholen liefert den zurückgenommenen Zustand", verlauf.wiederholen(a) == b)
	verlauf.merken(a)
	verlauf.rueckgaengig(b)
	verlauf.merken(b)
	_pruefe("Neue Änderung leert den Wiederholen-Verlauf", not verlauf.kann_wiederholen())
	for i in range(EditorVerlauf.TIEFE + 20):
		verlauf.merken({"nr": i})
	var anzahl := 0
	while verlauf.kann_zurueck():
		verlauf.rueckgaengig({})
		anzahl += 1
	_pruefe("Der Verlauf ist auf %d Schritte begrenzt" % EditorVerlauf.TIEFE, anzahl == EditorVerlauf.TIEFE)
	var original := {"map": ["xy"], "doors": [{"pos": [1, 2]}]}
	var kopie := EditorVerlauf.kopie(original)
	kopie.map[0] = "zz"
	_pruefe("Eine Kopie ist unabhängig vom Original", original.map[0] == "xy")


## Ein Klick ändert die Karte; Rückgängig und Wiederholen stellen sie her. Gibt Karte vorher und nachher zurück.
func _pruefe_klick(editor: Control) -> Array:
	var karte_vorher := JSON.stringify(editor._daten.map)
	_aktion_auf(editor, Vector2i(1, 1), "zeichen", "W")
	var karte_nachher := JSON.stringify(editor._daten.map)
	_pruefe("Ein Klick ändert die Karte", karte_nachher != karte_vorher)
	editor._rueckgaengig()
	_pruefe("Rückgängig stellt die Karte vor dem Klick wieder her", JSON.stringify(editor._daten.map) == karte_vorher)
	editor._wiederholen()
	_pruefe("Wiederholen stellt den Klick wieder her", JSON.stringify(editor._daten.map) == karte_nachher)
	return [karte_vorher, karte_nachher]


## Die Grundfläche wird um einen Rand größer und lässt sich zurücknehmen.
func _pruefe_grundflaeche(editor: Control) -> void:
	var breite := String(editor._daten.map[0]).length()
	editor._rand[0].value = 1
	editor._rand[1].value = 0
	editor._rand[2].value = 0
	editor._rand[3].value = 0
	editor._grundflaeche_anwenden()
	_pruefe("Grundfläche wird geändert", String(editor._daten.map[0]).length() == breite + 1)
	editor._rueckgaengig()
	_pruefe("Rückgängig nimmt die Grundfläche zurück", String(editor._daten.map[0]).length() == breite)


## Tastenkürzel Strg+Z und Strg+Y.
func _pruefe_tasten(editor: Control, karte_vorher: String, karte_nachher: String) -> void:
	var strg_z := InputEventKey.new()
	strg_z.keycode = KEY_Z
	strg_z.pressed = true
	strg_z.ctrl_pressed = true
	editor._unhandled_key_input(strg_z)
	_pruefe("Strg+Z nimmt den Klick zurück", JSON.stringify(editor._daten.map) == karte_vorher)
	var strg_y := InputEventKey.new()
	strg_y.keycode = KEY_Y
	strg_y.pressed = true
	strg_y.ctrl_pressed = true
	editor._unhandled_key_input(strg_y)
	_pruefe("Strg+Y stellt den Klick wieder her", JSON.stringify(editor._daten.map) == karte_nachher)


## Ohne Verlauf bleibt die Karte unverändert und der Editor meldet das.
func _pruefe_ohne_verlauf(editor: Control, karte_nachher: String) -> void:
	editor._verlauf.leeren()
	editor._rueckgaengig()
	_pruefe("Ohne Verlauf bleibt die Karte unverändert", JSON.stringify(editor._daten.map) == karte_nachher)
	_pruefe("Ohne Verlauf erscheint eine Meldung", editor._meldung.text == Texte.t("editor.nichts_rueckgaengig"))


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1


## Wie der Bauherr: eine Kachel der Leiste wählen und ins Feld klicken, sonst den Knopf zum angeklickten Objekt drücken.
func _aktion_auf(editor: Control, feld: Vector2i, art: String, param: String) -> void:
	var kachel: Button = editor._palette.kachel(art, param)
	if kachel != null:
		kachel.button_pressed = true
		editor._klick(feld)
		editor._werkzeuge.waehle("auswahl")
		return
	editor._waehle(feld)
	for i in range(editor._aktion_liste.size()):
		if editor._aktion_liste[i].kind == art and editor._aktion_liste[i].param == param:
			editor._aktion_gewaehlt(i)
			return
