extends SceneTree
## Beute wird als Textschlüssel gespeichert und erst bei der Anzeige übersetzt (Spielstand bleibt sprachunabhängig).
## Aufruf: godot --headless --path godot --script res://tests/test_beute_schluessel.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var target: Dictionary = GameData.TARGETS["kiosk"]
	var s := Sim.new()
	s._setup(target, [], {}, {"eta": 0.0})
	var ok_schluessel := true
	var ok_uebersetzt := true
	for lid in s.loot:
		var l: Dictionary = s.loot[lid]
		if not l.has("key") or str(l.key) == "":
			ok_schluessel = false
		elif Texte.t(str(l.key)) != str(l.name):
			ok_uebersetzt = false
	_check(not s.loot.is_empty() and ok_schluessel, "jede Beute hat einen Textschlüssel")
	_check(ok_uebersetzt, "der Schlüssel übersetzt sich zum angezeigten Namen")
	var gespeichert: Array = s._loot_keys(false)
	_check(gespeichert.size() == s.loot.size() - s.loot.values().filter(func(l): return l.kat == "deko").size(), "Rückgabe der Beute-Liste enthält nur Schlüssel ohne Dekoobjekte")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
