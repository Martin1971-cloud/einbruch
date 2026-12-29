extends SceneTree
## Prüft: Ein Klick auf ein Gebäude in der Stadt zeigt das neue Ziel sofort im Schild, und der zweite Reiter heißt „Team“.
## Aufruf: godot --headless --path . --script res://tests/test_zielschild.gd

var _fehler := 0

func _check(ok: bool, was: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + was)
	if not ok:
		_fehler += 1

func _init() -> void:
	await process_frame
	var G = root.get_node("/root/Game")
	var texte = load("res://scripts/texte.gd")
	var daten = load("res://scripts/data.gd")
	G.reset()
	G.hints_enabled = false
	var ids: Array = daten.TARGETS.keys()
	G.unlocked[ids[1]] = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.go("town")
	await process_frame
	main.current._select(ids[1])
	await process_frame
	var erwartet: String = texte.t("vorhaben.ziel") % texte.t(daten.TARGETS[ids[1]].name)
	var schilder: Array = main.current.find_children("Zieltext", "Label", true, false)
	_check(schilder.size() == 1 and schilder[0].text == erwartet, "Das Zielschild nennt sofort das angeklickte Gebäude")
	_check(main.current._map.selected == ids[1], "Die Karte markiert das Ziel")
	_check(texte.t("nav.organisation") == "Team", "Der zweite Reiter heißt „Team“")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
