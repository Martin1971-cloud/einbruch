extends SceneTree
## Prüft die Sitzgrenze in der Simulation: mehr Personen als Sitze im Fluchtwagen brechen den Einbruch ab.
## Aufruf: godot --headless --path . --script res://tests/test_sitze_sim.gd
var _fails := 0


func _init() -> void:
	var kiosk: Dictionary = GameData.TARGETS["kiosk"]
	var zu_viele := _lauf(kiosk, 3, "kleinwagen")
	_pruefe("3 Personen im Kleinwagen (2 Sitze): Abbruch", zu_viele.status == "ABBRUCH")
	_pruefe("3 Personen im Kleinwagen: Grund nennt Personen und Sitze", zu_viele.reason == Texte.t("end.sitze") % [3, 2])
	var passt := _lauf(kiosk, 2, "kleinwagen")
	_pruefe("2 Personen im Kleinwagen (2 Sitze): kein Sitz-Abbruch", passt.reason != Texte.t("end.sitze") % [2, 2])
	var kombi := _lauf(kiosk, 3, "kombi")
	_pruefe("3 Personen im Kombi (5 Sitze): kein Sitz-Abbruch", kombi.reason != Texte.t("end.sitze") % [3, 5])
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Ein Lauf mit n Personen ohne Pläne: nur der Abbruchgrund zählt.
func _lauf(target: Dictionary, n: int, car: String) -> Dictionary:
	var team := []
	var plans := {}
	for i in n:
		var d: Dictionary = GameData.CREW[i].duplicate(true)
		d["gear"] = ["gloves"]
		team.append(d)
		plans[d.id] = []
	var s := Sim.create(target, team, plans, GameData.car_now(car, 85.0))
	return {"status": s.status, "reason": s.ended_reason}


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
