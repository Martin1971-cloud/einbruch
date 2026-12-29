extends SceneTree
## Erste Schritte in der Stadt: jeder Schritt erscheint einmal, „Ausblenden“ schaltet alle aus,
## und ohne Hinweise erscheint nichts.
## Aufruf: godot --headless --path . --script res://tests/test_stadt_hilfe.gd

var _fails := 0
var G: Node


func _g() -> Node:
	return root.get_node("/root/Game")


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


var _gelaufen := false


func _process(_d: float) -> bool:
	if _gelaufen:
		return false
	_gelaufen = true
	print("== Erste Schritte in der Stadt ==")
	G = _g()
	G.hints_enabled = true
	G.hints_seen = {}
	_check(G.stadt_schritt() == "karte", "der erste Schritt ist die Karte")
	G.hints_seen["stadt_karte"] = true
	_check(G.stadt_schritt() == "auswahl", "nach der Karte kommt, was man in der Stadt wählen kann")
	G.hints_seen["stadt_auswahl"] = true
	_check(G.stadt_schritt() == "planung", "danach kommt der Hinweis zur Planung")
	G.hints_seen["stadt_planung"] = true
	_check(G.stadt_schritt() == "", "sind alle Schritte gesehen, erscheint nichts mehr")
	G.hints_seen = {}
	G.hints_seen["stadt_aus"] = true
	_check(G.stadt_schritt() == "", "Ausblenden schaltet alle Schritte aus")
	G.hints_seen = {}
	G.hints_enabled = false
	_check(G.stadt_schritt() == "", "ohne Hinweise erscheint nichts")
	G.hints_enabled = true

	print("")
	if _fails == 0:
		print("Alle Tests bestanden.")
	else:
		print("%d Test(s) fehlgeschlagen." % _fails)
	quit(_fails)
	return false
