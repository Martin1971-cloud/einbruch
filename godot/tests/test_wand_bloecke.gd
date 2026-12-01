extends SceneTree
## Wände als volle Blöcke: jede Wandzelle liegt in genau einem Block, Tür- und Fensterzellen bleiben frei,
## und kein Block überlappt einen anderen. Damit stoßen Ecken und Wandenden zusammen.
## Aufruf: godot --headless --path . --script res://tests/test_wand_bloecke.gd
var _fails := 0
## Gebäude, die noch im alten Raster (halbe Wände) liegen: werden bei der Umstellung auf ganze Felder hier entfernt.
const NOCH_NICHT_UMGESTELLT := ["testhaus", "curiosity", "juwelier"]


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _in(rect: Array, x: float, y: float) -> bool:
	return x > rect[0] and x < rect[2] and y > rect[1] and y < rect[3]


func _init() -> void:
	for id in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[id]
		if not t.has("fine") or NOCH_NICHT_UMGESTELLT.has(id):
			continue
		var paint: Array = t.fine.paint
		var bloecke := GameData.wand_bloecke(paint)
		var w_rects := []
		var offen_rects := []
		for r in paint:
			var rect := GameData._feld_rechteck(r)
			if String(r[4]) == "W":
				w_rects.append(rect)
			elif String(r[4]) == "D" or String(r[4]) == "F":
				offen_rects.append(rect)
		var fehler := 0
		var wz := 0
		var ww: float = float(t.fine.w) / 16.0
		var wh: float = float(t.fine.h) / 16.0
		for cy in range(int(wh)):
			for cx in range(int(ww)):
				var mx := cx + 0.5
				var my := cy + 0.5
				var ist_wand := false
				for rect in w_rects:
					if _in(rect, mx, my):
						ist_wand = true
				var ist_offen := false
				for rect in offen_rects:
					if _in(rect, mx, my):
						ist_offen = true
				var anzahl := 0
				for b in bloecke:
					if _in(b, mx, my):
						anzahl += 1
				if ist_wand and not ist_offen:
					wz += 1
					if anzahl != 1:
						fehler += 1
				elif anzahl != 0:
					fehler += 1
		_check(fehler == 0, "%s: jede Wandzelle genau einmal, Öffnungen und Boden frei (%d Wandzellen, %d Fehler)" % [id, wz, fehler])
		_check(wz > 0, "%s: hat Wandzellen" % id)
	print("Noch nicht umgestellt (Raster): %s" % ", ".join(NOCH_NICHT_UMGESTELLT))
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)
