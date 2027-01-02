extends SceneTree
## Aufgelegtes (Zeitungsstapel) liegt nur auf Theke oder Tisch, je Feld eines; Löschen nimmt zuerst das Obere.
## Aufruf: godot --headless --path . --script res://tests/test_deko_auflage.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var d := GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	d["deko"] = []
	var theke := Vector2i(11, 4)
	var boden := Vector2i(9, 3)
	var art := "kiosk_zeitungsstapel"
	_check(GebaeudeDeko.setze(d, boden, art) == "moebel.braucht_ablage", "nicht auf den Boden")
	_check(GebaeudeDeko.setze(d, theke, art) == "", "auf die Theke")
	_check(GebaeudeDeko.setze(d, theke, art) == "moebel.braucht_ablage", "nur ein Stapel je Feld")
	_check(GebaeudeDeko.setze(d, boden, "rundtisch") == "" and GebaeudeDeko.setze(d, boden, art) == "", "auf den Tisch")
	_check(GebaeudeDeko.eintrag_bei(d, boden).kind == art, "obenauf liegt der Stapel")
	GebaeudeDeko.entferne(d, boden)
	_check(GebaeudeDeko.eintrag_bei(d, boden).kind == "rundtisch", "der Tisch bleibt beim Wegnehmen")
	print("Fehler: %d" % _fails)
	quit(_fails)
