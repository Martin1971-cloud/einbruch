extends SceneTree
## Gebäudeformat: Version 2 steht in neuen und gespeicherten Dateien, Speichern und Lesen bleiben gleich.
## Aufruf: godot --headless --path . --script res://tests/test_gebaeude_format.gd
var _fails := 0


func _init() -> void:
	var leer := GebaeudeDatei.leer(5, 4, 1)
	_pruefe("Eine neue Datei hat die aktuelle Formatversion", int(leer.version) == GebaeudeDatei.FORMAT_VERSION)
	_pruefe("Die aktuelle Formatversion ist 2", GebaeudeDatei.FORMAT_VERSION == 2)

	var pfad := "user://test_gebaeude_format.json"
	leer.erase("version")
	_pruefe("Speichern schreibt die Version", GebaeudeDatei.speichere(pfad, leer))
	var gelesen := GebaeudeDatei.lade(pfad)
	_pruefe("Die gelesene Datei trägt die Version", int(gelesen.get("version", 0)) == GebaeudeDatei.FORMAT_VERSION)
	_pruefe("Die Karte bleibt beim Speichern gleich", gelesen.map == leer.map)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pfad))

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
