extends SceneTree
## Innenraum-Prüfung für die Transparenz der Vorderwand: Felder am linken und oberen Rand zählen zum Raum.
var _fails := 0


func _init() -> void:
	var raum := [4, 5, 10, 9]
	_check(RaumLage.im_raum(Vector2(4.0, 7.0), raum), "linker Rand (x = x0) zählt zum Raum")
	_check(RaumLage.im_raum(Vector2(4.0, 5.0), raum), "oberer Rand (y = y0) zählt zum Raum")
	_check(RaumLage.im_raum(Vector2(6.8, 8.3), raum), "Mitte des Raums zählt zum Raum")
	_check(not RaumLage.im_raum(Vector2(3.9, 7.0), raum), "Feld links vom Raum zählt nicht")
	_check(not RaumLage.im_raum(Vector2(10.0, 7.0), raum), "rechte Kante (x = x1) zählt nicht")
	_check(not RaumLage.im_raum(Vector2(6.0, 9.0), raum), "untere Kante (y = y1) zählt nicht")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
