extends SceneTree
## Laufwege: In keinem Gebäude stellt ein stehendes Zierstück einen Durchgang oder eine Tür zu, und der Editor lehnt
## so eine Stelle ab. Aufruf: godot --headless --path . --script res://tests/test_deko_laufweg.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	for datei in ["kiosk", "kuriositaet", "testhaus"]:
		var d: Dictionary = GebaeudeDatei.lade("res://gebaeude/%s.json" % datei)
		var zugestellt := []
		for e in d.get("deko", []):
			if not GebaeudeDeko.ist_flach(e) and not GebaeudeDeko.haengt(e) and not GebaeudeDeko.ist_auflage(e):
				zugestellt.append_array(GebaeudeDeko.felder(e).filter(func(f): return GebaeudeDeko.sperrt_durchgang(d, f))
						.map(func(f): return "%s %s" % [e.kind, f]))
		_check(zugestellt.is_empty(), "%s: Laufwege frei %s" % [datei, zugestellt])
		var doppelt := _doppelte_leuchten(d)
		_check(doppelt.is_empty(), "%s: keine zwei gleichen Leuchten nebeneinander %s" % [datei, doppelt])
	var kiosk: Dictionary = GebaeudeDatei.lade("res://gebaeude/kiosk.json")
	kiosk.deko = []
	var durchgang := Vector2i(11, 1)  # zwischen Nordwand und Theke
	_check(GebaeudeDeko.setze(kiosk, durchgang, "kiosk_bonbons") == "moebel.durchgang", "Der Weg hinter die Theke bleibt frei")
	_check(GebaeudeDeko.setze(kiosk, Vector2i(8, 5), "karton") == "moebel.durchgang", "Vor der Tür steht nichts")
	_check(GebaeudeDeko.setze(kiosk, Vector2i(10, 4), "kiosk_bonbons") == "", "Neben der Theke ist Platz")
	for art in ["kiosk_kuehltheke", "kiosk_getraenkekisten", "kiosk_tabakregal", "kiosk_warenregal", "kiosk_schild_getraenke", "kiosk_schild_zeitung"]:
		_check(GebaeudeDeko.braucht_wand({"kind": art}), "%s hat eine Rückseite und gehört an die Wand" % art)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Gleiche Leuchten im Umkreis von zwei Feldern wirken wie ein Versehen.
func _doppelte_leuchten(d: Dictionary) -> Array:
	var lampen: Array = d.get("deko", []).filter(func(e): return GameData.MOEBEL_MODELL.get(str(e.kind), {}).has("licht"))
	var doppelt := []
	for i in lampen.size():
		for j in range(i + 1, lampen.size()):
			var weg: Vector2i = (GebaeudeDeko.felder(lampen[i])[0] - GebaeudeDeko.felder(lampen[j])[0]).abs()
			if lampen[i].kind == lampen[j].kind and maxi(weg.x, weg.y) <= 2:
				doppelt.append("%s %s" % [lampen[j].kind, GebaeudeDeko.felder(lampen[j])[0]])
	return doppelt
