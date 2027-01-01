extends SceneTree
## Prüft die Zuladungs-Warnung im Planer: Beute in kg gegen die Zuladung des gewählten Fluchtwagens.
## Ohne alle Informationen (Umsehen und Informant) nur ein allgemeiner Hinweis; mit allen Informationen die Zahlen.
## Aufruf: godot --headless --path . --script res://tests/test_fahrzeug_warnung.gd
var _fails := 0
var _frames := 0
var _main: Node
var _G: Node


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


## Setzt das Team auf die ersten n Crew-Mitglieder (ohne Ausrüstung)
func _setze_team(n: int) -> void:
	_G.team = []
	for i in n:
		var d: Dictionary = GameData.CREW[i].duplicate(true)
		d["gear"] = []
		_G.team.append(d)


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		_richte_planer_ein()
	elif _frames == 6:
		_pruefe_zuladung(_main.current)
		print("Ergebnis: %s" % ("ok" if _fails == 0 else "%d Fehler" % _fails))
		quit(1 if _fails > 0 else 0)
	return false


## Spielstand: Kiosk als Ziel, Teo im Team, Kleinwagen als Fluchtwagen.
func _richte_planer_ein() -> void:
	_G = root.get_node("/root/Game")
	_G.reset()
	_G.target_id = "kiosk"
	for tid in GameData.TOOLS:
		_G.tools_owned[tid] = true
	_setze_teo()
	_G.car_id = "kleinwagen"
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_main.go("planner")


## Setzt das Team auf Teo (ohne Ausrüstung). Der Planer hält seine Pläne nur für dieses Team.
func _setze_teo() -> void:
	_G.team = []
	for c in GameData.CREW:
		if c.id == "teo":
			var d: Dictionary = c.duplicate(true)
			d["gear"] = []
			_G.team.append(d)


## Alle Prüfungen des Planers. Die Reihenfolge bestimmt die Ausgabe.
func _pruefe_zuladung(p) -> void:
	print("Ohne alle Informationen")
	_G.setze_ermittlung("kiosk", 1)
	_check(p._koennte_zuladung(), "Kleinwagen: allgemeiner Hinweis, dass die Zuladung zu klein sein könnte")
	_check(p._zuladung_luecke() == 0.0, "Ohne alle Informationen: keine Zahlen")
	print("Mit allen Informationen")
	_G.setze_ermittlung("kiosk", 2)
	var beute: float = p._beute_gewicht()
	_check(not p._koennte_zuladung(), "Mit allen Informationen: kein allgemeiner Hinweis mehr")
	_check(absf(p._zuladung_luecke() - maxf(0.0, beute - 6.0)) < 0.001, "Kleinwagen (6 kg): Überschuss %.1f kg Beute (%.1f kg)" % [p._zuladung_luecke(), beute])
	print("Wagen mit ausreichender Zuladung")
	_G.car_id = "kombi"
	_check(p._zuladung_luecke() == 0.0, "Kombi (20 kg): keine Warnung für den Kiosk (%.1f kg Beute)" % beute)
	_check(not p._koennte_zuladung(), "Kombi mit allen Informationen: kein allgemeiner Hinweis")
	_pruefe_sitze(p)
	_pruefe_speicherwarnung(p)
	_pruefe_wagenauswahl(p)


## Sitze des Fluchtwagens gegen die Personenzahl im Team.
func _pruefe_sitze(p) -> void:
	print("Sitze des Fluchtwagens")
	_setze_team(3)
	_G.car_id = "kleinwagen"
	_check(p._sitze_zu_klein(), "3 Personen im Kleinwagen (2 Sitze): zu klein")
	_G.car_id = "kombi"
	_check(not p._sitze_zu_klein(), "3 Personen im Kombi (5 Sitze): passt")
	_G.car_id = "sport"
	_check(p._sitze_zu_klein(), "3 Personen im Sportwagen (2 Sitze): zu klein")
	_setze_team(2)
	_G.car_id = "kleinwagen"
	_check(not p._sitze_zu_klein(), "2 Personen im Kleinwagen (2 Sitze): passt")


## Beim Speichern zählt nur die Beute, die im Plan zum Nehmen steht.
func _pruefe_geplantes_gewicht(p) -> void:
	var vorher: Dictionary = p.target
	var plaene: Dictionary = p.plans
	p.target = vorher.duplicate(true)
	p.target.loot[0]["weight"] = 30.0
	p.plans = {}
	_check(p._speicher_warnung() == "", "Schwere Beute im Gebäude, aber nicht geplant: keine Speicherwarnung")
	p.plans = {"teo": [{"t": "TAKE", "loot": p.target.loot[0].id}]}
	_check(p._speicher_warnung() == Texte.t("plan.zuladung_plan") % [30, 6], "Geplante Beute zu schwer: Speicherwarnung nennt ihr Gewicht")
	p.target = vorher
	p.plans = plaene


## Warnungen beim Speichern eines Plans.
func _pruefe_speicherwarnung(p) -> void:
	_pruefe_geplantes_gewicht(p)
	print("Warnung beim Speichern")
	_check(p._speicher_warnung() == "", "2 Personen, Kleinwagen, alle Informationen: keine Speicherwarnung")
	_setze_team(3)
	_check(p._speicher_warnung() != "", "3 Personen im Kleinwagen: Speicherwarnung")
	_G.car_id = ""
	_check(p._speicher_warnung() != "", "Kein Wagen gewählt: Speicherwarnung")
	_G.car_id = "kleinwagen"
	_setze_team(2)
	_G.setze_ermittlung("kiosk", 1)
	_check(p._speicher_warnung() == Texte.t("plan.zuladung_vielleicht") % 6, "Ohne alle Informationen: Hinweis, dass die Zuladung zu klein sein könnte")
	_G.setze_ermittlung("kiosk", 2)


## Wagenauswahl im Planer: Liste nur mit gekauften Wagen, Auswahl setzt den Fluchtwagen.
func _pruefe_wagenauswahl(p) -> void:
	print("Wagenauswahl im Planer")
	_setze_teo()
	_G.cars_owned = {"kombi": true, "kleinwagen": true}
	_G.car_id = "kombi"
	p._refresh_car_list()
	_check(p._car_ids == ["", "kleinwagen", "kombi"], "Liste: kein Wagen und die gekauften Wagen, kein ungekaufter")
	_check(p._car_opt.selected == 2, "Vorauswahl ist der gewählte Wagen (Kombi)")
	p._on_car_selected(1)
	_check(_G.car_id == "kleinwagen", "Auswahl setzt den Fluchtwagen im Spiel")
