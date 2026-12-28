extends SceneTree
## Ein zugeklappter Bereich gibt seinen Platz ab, aufgeklappt nimmt er ihn wieder.
## Aufruf: godot --headless --path . --script res://tests/test_klappen.gd
var _fails := 0


func _check(ok: bool, name: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1


func _init() -> void:
	await process_frame
	var ui := load("res://scripts/ui/ui.gd")
	var spalte := VBoxContainer.new()
	spalte.size = Vector2(300, 600)
	var oben: PanelContainer = ui.fold("oben", Label.new())
	var unten: PanelContainer = ui.fold("unten", Label.new())
	for b in [oben, unten]:
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		spalte.add_child(b)
		ui.weicht(b, b)
	root.add_child(spalte)
	await process_frame
	var vorher := unten.size.y
	var kopf: Button = oben.get_child(0).get_child(0)
	kopf.button_pressed = false
	await process_frame
	_check(unten.size.y > vorher + 100.0 and oben.size.y < vorher, "Zugeklappt bekommt der andere Bereich den Platz (%d statt %d)" % [unten.size.y, vorher])
	kopf.button_pressed = true
	await process_frame
	_check(absf(unten.size.y - vorher) < 2.0, "Aufgeklappt ist es wie vorher")
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
