extends SceneTree
## Deko erscheint im Planungsfenster und im Gebäude-Editor als Bild: jedes Stück außer dem Wandbild hat eines,
## Teppiche füllen ihre Fläche und liegen unter den Möbeln.
## Aufruf: godot --headless --path . --script res://tests/test_deko_bilder.gd

var _fails := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for id in GameData.DEKO:
		var eintraege: Array = GameData.DEKO[id]
		var moebel := eintraege.filter(func(e): return str(e.kind) != "bild")
		var bilder := EditorBilder.deko(eintraege)
		_check(bilder.size() == moebel.size(), "%s: %d von %d Dekostücken haben ein Bild" % [id, bilder.size(), moebel.size()])
	var teppich := {"kind": "teppich", "rect": [16, 16, 64, 48]}
	var fass := {"kind": "fass", "rect": [0, 0, 16, 16]}
	var paar := EditorBilder.deko([fass, teppich])
	_check(paar.size() == 2 and paar[0].fuellen and paar[0].platz == Rect2(1, 1, 3, 2), "Teppich liegt unten und füllt seine Fläche")
	var flaeche := Rect2(0, 0, 32, 32)
	var ziel := EditorBilder.lage(flaeche, paar[1].bild, false)
	var mass: Vector2 = paar[1].bild.get_size()
	_check(flaeche.grow(0.01).encloses(ziel) and absf(ziel.size.x / ziel.size.y - mass.x / mass.y) < 0.01, "Möbel wird eingepasst, nicht verzerrt")
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + text)
	if not ok:
		_fails += 1
