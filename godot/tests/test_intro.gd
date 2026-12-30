extends SceneTree
## Prüft: Das Intro zeigt alle Bilder mit Text, blättert per Klick und Taste, lässt sich überspringen und folgt auf ein neues Spiel.
## Aufruf: godot --headless --path . --script res://tests/test_intro.gd

var _fehler := 0
var _main: Node

func _check(ok: bool, was: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + was)
	if not ok:
		_fehler += 1

func _taste(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	_main.current._input(ev)

func _init() -> void:
	await process_frame
	var daten = load("res://scripts/data.gd")
	var texte = load("res://scripts/texte.gd")
	_check(ResourceLoader.exists("res://audio/intro.ogg"), "Das Intro hat seine eigene Musik")
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	_main.go("slots", {"mode": "neu"})
	await process_frame
	_main.current._beginne(0, false, false)
	await process_frame
	_check(_main.current.get_script().resource_path.ends_with("intro.gd"), "Nach „Neues Spiel“ läuft das Intro")
	for i in range(daten.INTRO.size()):
		var seite: Dictionary = daten.INTRO[i]
		_check(_main.current.seite == i and _main.current._text.text == texte.t(seite.text), "Bild %d zeigt seinen Text" % (i + 1))
		_check(ResourceLoader.exists(seite.bild), "Bild %d ist vorhanden" % (i + 1))
		if i < daten.INTRO.size() - 1:
			_taste(KEY_SPACE)
			await process_frame
	_check(_main.current._weiter.text == texte.t("intro.beginnen"), "Das letzte Bild bietet „Beginnen“ an")
	_main.current._weiter.pressed.emit()
	await process_frame
	_check(_main.current.get_script().resource_path.ends_with("town.gd"), "Danach beginnt das Spiel in der Stadt")
	_main.go("intro", {"danach": "title"})
	await process_frame
	_taste(KEY_ESCAPE)
	await process_frame
	_check(_main.current.get_script().resource_path.ends_with("title.gd"), "Esc überspringt und führt zurück zum Titel")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
