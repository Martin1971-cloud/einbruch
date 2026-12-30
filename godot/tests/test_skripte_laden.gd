extends SceneTree
## Prüft: Jedes Skript des Projekts lässt sich laden. Auch Hilfs- und Prüfskripte, die kein Test ausführt,
## meldet sonst erst der Godot-Editor beim Öffnen als Parse-Fehler.
## Aufruf: godot --headless --path . --script res://tests/test_skripte_laden.gd


func _init() -> void:
	await process_frame
	var pfade := _skripte("res://")
	var defekt := pfade.filter(func(pfad: String) -> bool:
		var skript := load(pfad) as GDScript
		return skript == null or not skript.can_instantiate())
	print(("  ok   " if defekt.is_empty() else "  FAIL ") + "%d Skripte geladen %s" % [pfade.size(), str(defekt)])
	print("Ergebnis: %d Fehler" % defekt.size())
	quit(1 if not defekt.is_empty() else 0)


func _skripte(ordner: String) -> Array:
	var pfade: Array = []
	for datei in DirAccess.get_files_at(ordner):
		if datei.ends_with(".gd"):
			pfade.append(ordner.path_join(datei))
	for unter in DirAccess.get_directories_at(ordner):
		if not unter.begins_with("."):
			pfade.append_array(_skripte(ordner.path_join(unter)))
	return pfade
