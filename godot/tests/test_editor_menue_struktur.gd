extends SceneTree
## Die Kopfleiste des Editors: Datei, Bearbeiten und Ansicht sind Menüs mit den richtigen Befehlen, und die
## Befehle stehen je Menü einmal. Aufruf: godot --headless --path . --script res://tests/test_editor_menue_struktur.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kiosk")

	var menues := {}
	for m in editor.find_children("*", "MenuButton", true, false):
		menues[m.text] = m.get_popup()
	for titel in ["editor.menue_datei", "editor.menue_bearbeiten", "editor.menue_ansicht"]:
		_pruefe("Kopfleiste hat das Menü %s" % Texte.t(titel), menues.has(Texte.t(titel)))
	_pruefe("Datei enthält Neu, Speichern und Beenden", _eintraege(menues.get(Texte.t("editor.menue_datei"))) == [Texte.t("editor.neu"), Texte.t("editor.speichern"), Texte.t("editor.beenden")])
	_pruefe("Bearbeiten enthält Rückgängig, Wiederholen und Grundfläche", _eintraege(menues.get(Texte.t("editor.menue_bearbeiten"))) == [Texte.t("editor.rueckgaengig"), Texte.t("editor.wiederholen"), Texte.t("editor.grundflaeche_oeffnen")])
	_pruefe("Ansicht enthält den Zoom", _eintraege(menues.get(Texte.t("editor.menue_ansicht"))) == [Texte.t("editor.zoom_gross"), Texte.t("editor.zoom_klein"), Texte.t("editor.zoom_normal")])

	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Die Titel der Einträge eines Popups, in Reihenfolge.
func _eintraege(liste: PopupMenu) -> Array:
	var namen := []
	if liste == null:
		return namen
	for nr in liste.item_count:
		namen.append(liste.get_item_text(nr))
	return namen


func _pruefe(name: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FEHL", name])
	if not ok:
		_fails += 1
