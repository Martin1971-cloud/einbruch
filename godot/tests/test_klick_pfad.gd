extends SceneTree
## Prüft den Weg über die Knöpfe, so wie ein Spieler ihn klickt:
## Stadt -> Organisation (Beispielteam, anheuern) -> Planung (Beispielplan) -> Ausführung -> Auswertung.
## Aufruf: godot --headless --path godot --script res://tests/test_klick_pfad.gd

var _frames := 0
var _stage := -1
var _main: Node
var G: Node


func _process(_delta: float) -> bool:
	_frames += 1
	if _stage == -1 and _frames == 2:
		_starte()
	elif _stage == 0 and _frames == 3:
		_stufe_titel()
	elif _stage == 1 and _frames == 3:
		_stufe_stadt()
	elif _stage == 2 and _frames == 3:
		_stufe_organisation()
	elif _stage == 3 and _frames == 3:
		_stufe_planung()
	elif _stage == 4 and _frames == 3:
		_stufe_ausfuehrung_start()
	elif _stage == 5:
		return _stufe_ausfuehrung_warten()
	elif _stage == 6 and _frames == 3:
		_stufe_auswertung()
	elif _stage == 7 and _frames == 3:
		_stufe_ende()
		return true
	return false


## Spielstand: Leihwagen, Geld für das Beispielteam, Ermittlungsstufe 1.
func _starte() -> void:
	G = root.get_node("/root/Game")
	G.reset()
	G.car_id = "limo"  # Leihwagen im Autoverleih gemietet
	G.money = 30000  # Beispielteam kostet mehr als das Startkapital
	G.setze_ermittlung("kiosk", 1)  # Teamplanung erst nach Ermittlung (Stufe 1)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_weiter(0)


func _weiter(stufe: int) -> void:
	_stage = stufe
	_frames = 0


func _stufe_titel() -> void:
	print("1 Titel: %s" % _main.current.get_script().resource_path)
	_main.go("town")
	_weiter(1)


func _stufe_stadt() -> void:
	print("2 Stadt geladen")
	_main.go("organisation")
	_weiter(2)


func _stufe_organisation() -> void:
	_main.current._on_example()
	print("3 Beispielteam: %s" % _main.current._msg.text)
	_main.current._on_confirm()
	_weiter(3)


func _stufe_planung() -> void:
	print("4 Planung: Team %d Personen" % G.team.size())
	_main.current._on_example()
	print("5 Beispielplan geladen")
	var p = _main.current
	print("   Vorschau: %s" % p._preview.text.split("\n")[0])
	# Ausführung läuft nur mit einer gespeicherten Planung: erst speichern, dann wählen
	p._save_plan()
	p._ask_plan_for_execution()
	var auswahl: Array = p.get_children().filter(func(n): return n is PopupPanel)
	var knopf: Button = auswahl[-1].get_child(0).get_child(1)
	knopf.pressed.emit()
	_weiter(4)


func _stufe_ausfuehrung_start() -> void:
	var ex = _main.current
	var tempo: Array = ex.find_children("*", "OptionButton", true, false).filter(func(w): return w.item_count == GameData.AUSFUEHRUNG_TEMPI.size())
	if ex.speed != 2.0 or tempo.size() != 1 or tempo[0].get_item_text(tempo[0].selected) != "2x":
		push_error("Ausführung beginnt nicht mit 2x")
		quit(1)
	for figur in ex._crew_nodes.values():
		if figur.get_node("Umriss").render_priority >= figur.get_node("Sprite").render_priority:
			push_error("Umriss würde die Figur zudecken")
			quit(1)
	ex.speed = 16.0
	_weiter(5)


## Wartet, bis die Ausführung endet. Gibt true zurück, wenn der Test abbricht.
func _stufe_ausfuehrung_warten() -> bool:
	var ex2 = _main.current
	if ex2.finished:
		print("6 Ausführung beendet: %s – %s" % [ex2.sim.status, ex2.sim.ended_reason])
		ex2._on_result()
		_weiter(6)
	elif _frames > 60 * 240:
		print("FEHLER: Ausführung endet nicht")
		quit(1)
		return true
	return false


func _stufe_auswertung() -> void:
	print("7 Auswertung: %s" % _main.current.get_script().resource_path)
	_main.go("town")
	_weiter(7)


func _stufe_ende() -> void:
	print("8 Zurück in der Stadt. Geld: %d €, Fahndung: %d %%, Tag %d %s" % [G.money, int(G.heat), G.day, G.clock_text()])
	quit(0)
