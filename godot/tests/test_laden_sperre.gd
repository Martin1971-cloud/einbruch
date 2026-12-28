extends SceneTree
## Prüft die Sperre im Laden und Autohaus: gesperrte Artikel sind ausgegraut und mit Hinweis versehen.
var _fails := 0
var _frames := 0
var _main: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _buttons(node: Node, out: Array) -> Array:
	if node is Button:
		out.append(node)
	for c in node.get_children():
		_buttons(c, out)
	return out


func _find(btns: Array, part: String) -> Button:
	for b in btns:
		if str((b as Button).text).contains(part):
			return b
	return null


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		root.get_node("/root/Game").reset()
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("shop", {"kind": "laden"})
	elif _frames == 6:
		var G = root.get_node("/root/Game")
		var btns := _buttons(_main.current, [])
		var glas := _find(btns, "Glasschneider")
		var axt := _find(btns, "Axt")
		var bohr := _find(btns, "Bohrmaschine")
		_check(glas != null and _kaufbar(glas), "Glasschneider ist von Anfang an kaufbar (Stufe 0)")
		_check(axt != null and not _kaufbar(axt) and axt.text.contains("gesperrt") and _unten().contains("Kiosk"), "Axt ist gesperrt mit Hinweis (Stufe 1)")
		_check(bohr != null and not _kaufbar(bohr) and bohr.text.contains("gesperrt"), "Bohrmaschine ist gesperrt (Stufe 2, ohne Hinweis auf das Prüfgebäude)")
		G.stufe["kiosk"] = 1
		_main.current._build()
	elif _frames == 8:
		var btns := _buttons(_main.current, [])
		var axt := _find(btns, "Axt")
		_check(axt != null and _kaufbar(axt), "Nach dem Kiosk ist die Axt kaufbar")
		_check(_find(btns, "Bohrmaschine") != null and not _kaufbar(_find(btns, "Bohrmaschine")), "Bohrmaschine bleibt bis zur Stufe 2 gesperrt")
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false



## Kachel wählen und am Knopf unten ablesen, ob man das Stück kaufen kann.
func _kaufbar(kachel: Button) -> bool:
	kachel.pressed.emit()
	return not _main.current._handel.knoepfe[0].disabled


## Was unten zum gewählten Stück steht.
func _unten() -> String:
	var text := ""
	for l in _main.current._handel.find_children("*", "Label", true, false):
		text += str(l.text) + "\n"
	return text
