extends SceneTree
## Jede Wache hat ein Bild (Schlüssel für die Pixelfigur), und zu dem Schlüssel gibt es das Standbild in allen acht Richtungen.
## Aufruf: godot --headless --path . --script res://tests/test_wache_bild.gd
var _fails := 0


func _init() -> void:
	for ziel_id in GameData.TARGETS:
		for g in GameData.TARGETS[ziel_id].get("guards", []):
			var ok_feld: bool = g.has("bild")
			_check(ok_feld, "%s/%s hat ein Feld bild" % [ziel_id, g.id])
			if ok_feld:
				for richtung in FigurRichtung.RICHTUNGEN_8:
					var pfad := "res://assets/sprites/%s_%s_stehen.png" % [g.bild, richtung]
					_check(ResourceLoader.exists(pfad), "%s/%s: Standbild %s vorhanden" % [ziel_id, g.id, pfad.get_file()])
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
