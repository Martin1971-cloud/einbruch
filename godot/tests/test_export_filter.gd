extends SceneTree
## Export: nur verwendete und geprüfte Dateien. Jede Exportvorlage schließt das Archiv aus, und Musik liegt nur dort
## oder unter res://audio, wo jedes Stück vom Spiel abgespielt wird.
## Aufruf: godot --headless --path . --script res://tests/test_export_filter.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var cfg := ConfigFile.new()
	_check(cfg.load("res://export_presets.cfg") == OK, "Exportvorlagen lesbar")
	for abschnitt in cfg.get_sections():
		if abschnitt.ends_with(".options"):
			continue
		var aus := str(cfg.get_value(abschnitt, "exclude_filter", "")).split(",")
		_check("assets/archiv/*" in aus, "%s schließt das Archiv aus" % cfg.get_value(abschnitt, "name", abschnitt))
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	for datei in DirAccess.get_files_at("res://audio"):
		if datei.ends_with(".ogg"):
			_check('play_music("%s")' % datei.get_basename() in main, "%s wird im Spiel abgespielt" % datei)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
