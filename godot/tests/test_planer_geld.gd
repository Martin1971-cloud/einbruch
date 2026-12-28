extends SceneTree
## Geld im Planer: Der Kontostand steht in der Statuszeile. Ohne eingeplante Beute gibt es weder Verlust noch Warnung,
## eingeplante Beute zählt mit Gewinn oder Verlust.
## Aufruf: godot --headless --path . --script res://tests/test_planer_geld.gd
var _fails := 0
var _frames := 0
var _main: Node
var _G: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_richte_team_ein()
	elif _frames == 6:
		_pruefe()
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false


func _richte_team_ein() -> void:
	_G = root.get_node("/root/Game")
	_G.reset()
	_G.setze_ermittlung("kiosk", 1)
	for tid in GameData.TOOLS:
		_G.tools_owned[tid] = true
	_G.target_id = "kiosk"
	_G.team = []
	for c in GameData.CREW:
		if c.id == "teo":
			var d: Dictionary = c.duplicate(true)
			d["gear"] = []
			_G.team.append(d)
	_G.car_id = "limo"
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_main.go("planner")


func _pruefe() -> void:
	var p = _main.current
	p._on_preview()
	var felder: Dictionary = p._status.felder
	_check(felder.konto.text == Texte.t("plan.st_konto") % GameData.geld(_G.money), "Die Statuszeile nennt den Kontostand")
	_check(felder.konto.tooltip_text.contains(GameData.geld(_G.money - _G.einsatzkosten())), "Beim Darüberfahren steht, was nach dem Start bleibt")
	_check(felder.gewinn.text == Texte.t("plan.st_nur_kosten") % GameData.geld(_G.einsatzkosten()), "Ohne Beute im Plan stehen dort die Kosten statt eines Verlusts")
	_check(felder.gewinn.tooltip_text.contains(GameData.loot_text(p.target, 1)) and not felder.gewinn.tooltip_text.contains("28.000"), "Der Wert der ganzen Beute steht als Spanne in den Einzelheiten")
	_check(not p._preview.text.contains(Texte.t("plan.honorar_warnung")), "Ohne Beute im Plan keine Verlustwarnung")
	p._on_example()
	# Der Beispielplan holt nur die Kasse: das deckt die Kosten nicht, also ein echter Verlust mit Warnung
	var netto: int = int(p._res.schaetzung) - _G.einsatzkosten()
	_check(netto < 0 and felder.gewinn.text == Texte.t("plan.st_gewinn") % GameData.geld(netto), "Eingeplante Beute unter den Kosten: Verlust mit einem Minus (%s)" % felder.gewinn.text)
	_check(p._preview.text.contains("Verlust"), "Dann erscheint die Verlustwarnung")
