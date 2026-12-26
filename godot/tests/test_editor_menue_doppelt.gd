extends SceneTree
## In der Leiste des Editors steht jeder Eintrag einmal, jede Kachel hat einen Namen, und Doppelstücke fürs
## Prüfgebäude stehen unter einer eigenen Überschrift.
## Aufruf: godot --headless --path . --script res://tests/test_editor_menue_doppelt.gd
var _fails := 0


func _init() -> void:
	for sprache in ["de", "en"]:
		Texte.sprache = sprache
		var leiste := EditorPalette.new()
		var namen := {}
		var doppelt := []
		var ohne_text := []
		for k in leiste.kacheln:
			var e: Dictionary = k.get_meta("eintrag")
			var schluessel := "%s|%s" % [e.deko, e.name]
			if namen.has(schluessel):
				doppelt.append(e.name)
			namen[schluessel] = true
			if e.name.begins_with("editor.") or e.name.begins_with("beute.") or e.name.begins_with("moebel."):
				ohne_text.append(e.name)
		_pruefe("Keine doppelten Einträge (%s): %s" % [sprache, doppelt], doppelt.is_empty())
		_pruefe("Jede Kachel hat einen Namen (%s): %s" % [sprache, ohne_text], ohne_text.is_empty())
		leiste.free()
	Texte.sprache = "de"
	_pruefe("Das zweite Münzstück steht nur beim Prüfgebäude", EditorPalette.titel_von(GameData.ITEMS.muenzen_og) == Texte.t("editor.kat_pruefung"))
	_pruefe("Die Münzsammlung bleibt bei Metall", EditorPalette.titel_von(GameData.ITEMS.muenzen).begins_with(Texte.t("editor.kat_metall")))
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", name])
	if not ok:
		_fails += 1
