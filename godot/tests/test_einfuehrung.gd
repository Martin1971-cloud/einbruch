extends SceneTree
## Einführung im Grundriss: Schritte in Reihenfolge, abschaltbar, mit Hinweisen aus ganz still.
## Aufruf: godot --headless --path godot --script res://tests/test_einfuehrung.gd
var _fails := 0
var _frames := 0
var _main: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	var G = root.get_node("/root/Game")
	if _frames == 2:
		G.new_game_in_slot(0, true)
		_check(G.einfuehrung_naechster() == "person", "Am Anfang steht der erste Schritt an")
		G.hints_seen["einf_person"] = true
		_check(G.einfuehrung_naechster() == "feld", "Nach dem ersten Schritt kommt der zweite")
		G.hints_seen["einf_aus"] = true
		_check(G.einfuehrung_naechster() == "", "Übersprungen: kein Schritt mehr")
		G.new_game_in_slot(0, false)
		_check(G.einfuehrung_naechster() == "", "Ohne Hinweise: keine Einführung")
		G.new_game_in_slot(0, true, true)
		for s in GameData.EINFUEHRUNG:
			G.hints_seen["einf_" + s] = true
		_check(G.einfuehrung_naechster() == "werkzeug", "Ausführlich: nach den Schritten kommen die Erklärungen")
		for s in GameData.EINFUEHRUNG_AUSF:
			G.hints_seen["einf_" + s] = true
		_check(G.einfuehrung_naechster() == "", "Ausführlich: nach der letzten Erklärung ist Schluss")
		G.new_game_in_slot(0, true, false)
		for s in GameData.EINFUEHRUNG:
			G.hints_seen["einf_" + s] = true
		_check(G.einfuehrung_naechster() == "", "Kurz: nach den Schritten keine Erklärungen")
		G.new_game_in_slot(0, true)
		G.team = []
		for c in GameData.CREW:
			if c.id == "teo":
				var d: Dictionary = c.duplicate(true)
				d["gear"] = []
				G.team.append(d)
		G.target_id = "kiosk"
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("planner")
	elif _frames == 6:
		var p = _main.current
		_check(p._banner.visible and p._banner_lbl.text.begins_with("1."), "Planer: Leiste zeigt Schritt 1")
		p._on_pick("teo")
		_check(p._banner_lbl.text.begins_with("2."), "Auswahl einer Person: Leiste zeigt Schritt 2")
		_check(G.hints_seen.has("einf_person"), "Schritt 1 ist erledigt")
		p._banner_druck()
		_check(not p._banner.visible, "Überspringen blendet die Leiste aus")
		G.hints_enabled = true
		G.hints_seen = {}
		p._show_hint("glas")
		_check(p._banner.visible and p._banner_lbl.text.begins_with("Glas"), "Hinweis erscheint in der Leiste, ohne Fenster")
		p._banner_druck()
		_check(p._banner_hinweis == "", "Verstanden schließt den Hinweis")
		print("Fehler: %d" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
