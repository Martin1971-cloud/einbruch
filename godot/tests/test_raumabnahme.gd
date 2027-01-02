extends SceneTree
## Raumabnahme: Eine Änderung meldet genau ihre Etage wieder zur Prüfung.
## Aufruf: godot --headless --path . --script res://tests/test_raumabnahme.gd
const Abnahme := preload("res://tools/raumabnahme.gd")
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	var d := GebaeudeDatei.lade("res://gebaeude/kuriositaet.json")
	var eg: Array = Abnahme.etagen(d)[0].rows
	var og: Array = Abnahme.etagen(d)[1].rows
	var stand := {"k/eg": {"abdruck": Abnahme.abdruck(d, eg), "datum": "2027-01-01"}}
	_check(Abnahme.status(stand, "k/og", Abnahme.abdruck(d, og)).begins_with("prüfen"), "ohne Abnahme wird geprüft")
	_check(Abnahme.status(stand, "k/eg", Abnahme.abdruck(d, eg)).begins_with("abgenommen"), "unverändert bleibt abgenommen")
	var og_vorher := Abnahme.abdruck(d, og)
	d.deko = d.deko.filter(func(e): return e.kind != "lampe_steh")
	_check(Abnahme.status(stand, "k/eg", Abnahme.abdruck(d, eg)).contains("geändert"), "ein entferntes Stück meldet die Etage")
	_check(Abnahme.abdruck(d, og) == og_vorher, "die andere Etage bleibt unberührt")
	_check(Abnahme.etagen(GebaeudeDatei.lade("res://gebaeude/kiosk.json")).size() == 1, "ohne Etagen gibt es ein Erdgeschoss")
	print("Fehler: %d" % _fails)
	quit(_fails)
