extends SceneTree
## Gebäudedateien bleiben beim Laden und Speichern unverändert (Roundtrip).
## Aufruf: godot --headless --path . --script res://tests/test_editor_datei.gd
var _fails := 0


func _init() -> void:
	var ordner := DirAccess.open("res://gebaeude")
	var anzahl := 0
	for name in ordner.get_files():
		if not name.ends_with(".json"):
			continue
		anzahl += 1
		var pfad := "res://gebaeude/" + name
		var original := GebaeudeDatei.lade(pfad)
		var kopie := "user://roundtrip_%s" % name
		var ok := not original.is_empty() and GebaeudeDatei.speichere(kopie, original)
		var wieder := GebaeudeDatei.lade(kopie)
		var gleich := ok and wieder == original
		print(("  ok   " if gleich else "  FAIL ") + "%s: Laden und Speichern ohne Änderung" % name)
		if not gleich:
			_fails += 1
	_check(anzahl > 0, "Gebäudedateien gefunden (%d)" % anzahl)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1
